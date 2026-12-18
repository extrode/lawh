// what: scripted editor actions timed on the screen, for r2-act.sh. Activates <pid>, posts keys or scrolls with
//       CGEvent (HID tap, real key codes on a US layout so IMEs see them), and streams the pid's largest window with
//       ScreenCaptureKit, timing with each frame's SCStreamFrameInfo.displayTime (mach host time).
//   actprobe keys <pid> <token>...   tokens: menu:Find>Replace All and button:All (AXPress), click:fx,fy (a click at a
//                                    fraction of the window), a key chord (cmd+shift+l, right, enter, esc, bs, del, up, down, home, end,
//                                    pgdn, tab, space, a-z, 0-9, f), text:<ascii> (typed key by key), sleep:<ms>,
//                                    mark (t0 = the next key's post time; default: the last key). Prints
//                                    "first_ms settle_ms frames": first changed frame after t0, and the last changed
//                                    frame before the window holds still for 1.5 s (60 s cap; env
//                                    ACT_CAP_MS caps it, ACT_FIRST=1 ends at the first changed frame).
//   actprobe scroll <pid> fling|drag fling: 1.5 s of pixel scroll-wheel events at 120 Hz (40 px each, then momentum
//                                    phase); drag: mouse down on the vertical scrollbar's thumb (AXValueIndicator; else a pixel scan of the window's
//                                    right 16 pt; else 6 pt in, 90 pt down; stderr says which), drag to the
//                                    bottom in 1.5 s. Prints frame intervals of changed frames: "p50 p95 max frames
//                                    hitches refresh_hz dropped= moving_frames= span_ms=" (hitch: an interval over 1.5
//                                    refresh periods while moving; dropped: display frames with no new picture then).
//   actprobe axdump <pid>            node count, roles, and the focused element's role, value length, caret line and
//                                    selection, as VoiceOver gets them (no screen capture)
//   actprobe menus <pid> [Top]      the menu bar's titles, or one menu's items (indented submenus), through AX
//   actprobe buttons <pid>           every button of every window: title | description
//   actprobe rect <pid>              x,y,w,h (points, top left) of its largest on-screen window
//   actprobe ime on|off              on: enable and select Japanese Romaji (Kotoeri); off: select U.S., disable it
// use:  actprobe keys 1234 cmd+f text:NEEDLE mark enter
import AppKit
import Carbon
import CoreMedia
import Foundation
import ScreenCaptureKit

let a = CommandLine.arguments
var tb = mach_timebase_info_data_t(); mach_timebase_info(&tb)
func ms(_ t: UInt64) -> Double { Double(t) * Double(tb.numer) / Double(tb.denom) / 1e6 }
// a - b in ms without UInt64 underflow: a frame's displayTime can lie a little in the future of "now" (a trap before)
func msd(_ a: UInt64, _ b: UInt64) -> Double { (Double(a) - Double(b)) * Double(tb.numer) / Double(tb.denom) / 1e6 }
func fail(_ s: String) -> Never { print("actprobe: \(s)"); exit(3) }

if a[1] == "ime" {
    let jp = "com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese", us = "com.apple.keylayout.US"
    func find(_ id: String) -> TISInputSource? {
        let l = TISCreateInputSourceList([kTISPropertyInputSourceID as String: id] as CFDictionary, true)?.takeRetainedValue() as? [TISInputSource]
        return l?.first
    }
    let prevFile = "/tmp/r2-ime-prev"   // the source selected before "on", put back by "off"
    if a[2] == "on" { guard let s = find(jp) else { fail("no \(jp)") }
        let cur = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        if let p = TISGetInputSourceProperty(cur, kTISPropertyInputSourceID) {
            let id = Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
            if id != jp { try? id.write(toFile: prevFile, atomically: true, encoding: .utf8) } }
        TISEnableInputSource(s); usleep(300_000); print(TISSelectInputSource(s) == noErr ? "ime on" : "ime select failed") }
    else { let prev = (try? String(contentsOfFile: prevFile, encoding: .utf8)) ?? us
        if let u = find(prev) ?? find(us) { TISSelectInputSource(u) }; if let s = find(jp) { TISDisableInputSource(s) }; print("ime off (\(prev))") }
    exit(0)
}

let pid = pid_t(a[2])!
if a[1] == "axdump" {
    // the window's AX tree as VoiceOver reads it: per role a count, then the text element under focus and what it says
    let app = AXUIElementCreateApplication(pid)
    func attr(_ e: AXUIElement, _ n: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil }
    var roles: [String: Int] = [:]; var texts = 0; var total = 0
    func walk(_ e: AXUIElement, _ d: Int) {
        guard d < 25, total < 5000 else { return }; total += 1
        let r = attr(e, kAXRoleAttribute) as? String ?? "?"; roles[r, default: 0] += 1
        if let s = attr(e, kAXValueAttribute) as? String, s.count > 20 { texts += 1 }
        for c in (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { walk(c, d + 1) }
    }
    if let w = attr(app, kAXFocusedWindowAttribute) { walk(w as! AXUIElement, 0) }
    var focus = "none"
    if let f = attr(app, kAXFocusedUIElementAttribute) { let e = f as! AXUIElement
        let r = attr(e, kAXRoleAttribute) as? String ?? "?"; let v = attr(e, kAXValueAttribute) as? String
        var line = "-"; if let ln = attr(e, kAXInsertionPointLineNumberAttribute) as? Int { line = String(ln) }
        var sel = "-"; if let rv = attr(e, kAXSelectedTextRangeAttribute) { var cr = CFRange(); AXValueGetValue(rv as! AXValue, .cfRange, &cr); sel = "\(cr.location),\(cr.length)" }
        focus = "\(r) value_chars=\(v?.count ?? -1) caret_line=\(line) selection=\(sel)" }
    print("nodes=\(total) text_values=\(texts) focus: \(focus)")
    print(roles.sorted { $0.value > $1.value }.prefix(12).map { "\($0.key)=\($0.value)" }.joined(separator: " "))
    exit(0)
}
let codes: [String: CGKeyCode] = ["a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12,
    "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "=": 24, "9": 25, "7": 26,
    "-": 27, "8": 28, "0": 29, "]": 30, "o": 31, "u": 32, "[": 33, "i": 34, "p": 35, "enter": 36, "l": 37, "j": 38, "'": 39, "k": 40,
    ";": 41, "\\": 42, ",": 43, "/": 44, "n": 45, "m": 46, ".": 47, "tab": 48, "space": 49, "`": 50, "bs": 51, "esc": 53,
    "home": 115, "pgup": 116, "del": 117, "end": 119, "pgdn": 121, "left": 123, "right": 124, "down": 125, "up": 126]
let shifted: [Character: String] = ["|": "\\", "_": "-", ":": ";", "\"": "'", "<": ",", ">": ".", "?": "/", "!": "1", "@": "2",
    "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8", "(": "9", ")": "0", "+": "=", "{": "[", "}": "]", "~": "`"]
// the pid owning the frontmost normal window, from the window server (NSWorkspace is stale in a tool without an app loop)
func frontPid() -> Int {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    for w in list where (w[kCGWindowLayer as String] as? Int) == 0 { if let p = w[kCGWindowOwnerPID as String] as? Int { return p } }
    return -1
}
func guardFront() { if frontPid() != Int(pid) { print("actprobe: pid \(pid) lost the front to pid \(frontPid()); stopped, no more keys"); exit(5) } }
let src = CGEventSource(stateID: .hidSystemState)
func post(_ code: CGKeyCode, _ flags: CGEventFlags) -> UInt64 {
    guardFront()
    let d = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true)!, u = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)!
    d.flags = flags; u.flags = flags
    let t = mach_absolute_time(); d.post(tap: .cghidEventTap); usleep(2000); u.post(tap: .cghidEventTap); return t
}
func chord(_ s: String) -> UInt64 {
    var flags: CGEventFlags = []; var k = s
    if s.count > 1, s.contains("+") { let parts = s.split(separator: "+").map(String.init); k = parts.last!
        for m in parts.dropLast() { switch m { case "cmd": flags.insert(.maskCommand); case "shift": flags.insert(.maskShift)
            case "opt", "alt": flags.insert(.maskAlternate); case "ctrl": flags.insert(.maskControl); default: fail("modifier \(m)") } } }
    guard let c = codes[k.lowercased()] else { fail("key \(k)") }
    if k.count == 1, k != k.lowercased() { flags.insert(.maskShift) }
    return post(c, flags)
}
func typeText(_ s: String) -> UInt64 {
    var t: UInt64 = 0
    for ch in s { if let base = shifted[ch] { t = post(codes[base]!, .maskShift) }
        else if ch == " " { t = post(49, []) } else { t = chord(String(ch)) }; usleep(8000) }
    return t
}
func window() -> CGRect? {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    var best: CGRect?; var area = 0.0
    for w in list where (w[kCGWindowOwnerPID as String] as? Int) == Int(pid) && (w[kCGWindowLayer as String] as? Int) == 0 {
        guard let b = w[kCGWindowBounds as String] as? [String: Double] else { continue }
        let r = CGRect(x: b["X"]!, y: b["Y"]!, width: b["Width"]!, height: b["Height"]!)
        if r.width * r.height > area { area = r.width * r.height; best = r }
    }
    return best
}
if a[1] == "rect" { guard let w = window() else { fail("no window") }; print("\(Int(w.minX)),\(Int(w.minY)),\(Int(w.width)),\(Int(w.height))"); exit(0) }
// AX helpers: a menu item (menu:Top>Item), a button of the front window by title (button:All), a click at a fraction of
// the window (click:0.5,0.3), and the vertical scrollbar thumb's center
func axAttr(_ e: AXUIElement, _ n: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil }
func axKids(_ e: AXUIElement) -> [AXUIElement] { (axAttr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }
func axTitle(_ e: AXUIElement) -> String { (axAttr(e, kAXTitleAttribute) as? String) ?? "" }
func axFrame(_ e: AXUIElement) -> CGRect? {
    guard let p = axAttr(e, kAXPositionAttribute), let z = axAttr(e, kAXSizeAttribute) else { return nil }
    var pt = CGPoint(), sz = CGSize(); AXValueGetValue(p as! AXValue, .cgPoint, &pt); AXValueGetValue(z as! AXValue, .cgSize, &sz)
    return CGRect(origin: pt, size: sz) }
func axFind(_ e: AXUIElement, _ d: Int, _ hit: (AXUIElement) -> Bool) -> AXUIElement? {
    if hit(e) { return e }; guard d < 30 else { return nil }
    for c in axKids(e) { if let f = axFind(c, d + 1, hit) { return f } }; return nil }
func pressMenu(_ path: String) -> UInt64 {
    let parts = path.split(separator: ">").map(String.init); let app = AXUIElementCreateApplication(pid)
    guard let bar = axAttr(app, kAXMenuBarAttribute) else { fail("no menu bar") }
    var cur = bar as! AXUIElement
    for (i, name) in parts.enumerated() {
        guard let item = axKids(cur).first(where: { axTitle($0) == name }) ?? axKids(axKids(cur).first ?? cur).first(where: { axTitle($0) == name })
        else { fail("no menu item \(name)") }
        if i == parts.count - 1 { guardFront(); let t = mach_absolute_time(); AXUIElementPerformAction(item, kAXPressAction as CFString); return t }
        cur = axKids(item).first ?? item
    }
    return 0 }
func pressButton(_ title: String) -> UInt64 {
    let app = AXUIElementCreateApplication(pid)
    let wins = ((axAttr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [])
    guard let b = wins.lazy.compactMap({ axFind($0, 0, { (axAttr($0, kAXRoleAttribute) as? String) == "AXButton" &&
              (axTitle($0) == title || (axAttr($0, kAXDescriptionAttribute) as? String) == title) }) }).first else { fail("no button \(title)") }
    guardFront(); let t = mach_absolute_time(); AXUIElementPerformAction(b, kAXPressAction as CFString); return t }
func click(_ spec: String) -> UInt64 {
    guard let w = window() else { fail("no window") }; let f = spec.split(separator: ",").map { Double($0)! }
    let pt = CGPoint(x: w.minX + w.width * f[0], y: w.minY + w.height * f[1]); guardFront()
    let t = mach_absolute_time()
    CGEvent(mouseEventSource: src, mouseType: .leftMouseDown, mouseCursorPosition: pt, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(20_000)
    CGEvent(mouseEventSource: src, mouseType: .leftMouseUp, mouseCursorPosition: pt, mouseButton: .left)?.post(tap: .cghidEventTap)
    return t }
// the vertical scrollbar thumb: AXScrollBar (vertical) -> AXValueIndicator frame; else the right 16 pt of the window
// scanned for the topmost run of rows that differ from the strip's median color (an overlay or drawn thumb)
typealias CreateForRect = @convention(c) (CGDirectDisplayID, CGRect) -> Unmanaged<CGImage>?
func thumb(_ win: CGRect) -> (CGPoint, String)? {
    let app = AXUIElementCreateApplication(pid)
    if let w = axAttr(app, kAXFocusedWindowAttribute) {
        var bars: [AXUIElement] = []
        func walk(_ e: AXUIElement, _ d: Int) { guard d < 30 else { return }
            if (axAttr(e, kAXRoleAttribute) as? String) == "AXScrollBar", (axAttr(e, kAXOrientationAttribute) as? String) == "AXVerticalOrientation" { bars.append(e) }
            for c in axKids(e) { walk(c, d + 1) } }
        walk(w as! AXUIElement, 0)
        // the tallest vertical bar is the editor's
        if let bar = bars.max(by: { (axFrame($0)?.height ?? 0) < (axFrame($1)?.height ?? 0) }),
           let ind = axKids(bar).first(where: { (axAttr($0, kAXRoleAttribute) as? String) == "AXValueIndicator" }), let f = axFrame(ind), f.height > 2 {
            return (CGPoint(x: f.midX, y: f.minY + min(f.height / 2, 8)), "ax") }
    }
    guard let sym = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGDisplayCreateImageForRect") else { return nil }
    let strip = CGRect(x: win.maxX - 16, y: win.minY + 30, width: 16, height: win.height - 60)
    var did = CGMainDisplayID(); var cnt: UInt32 = 0
    CGGetDisplaysWithPoint(CGPoint(x: strip.midX, y: strip.midY), 1, &did, &cnt)
    let db = CGDisplayBounds(did)
    guard let img = unsafeBitCast(sym, to: CreateForRect.self)(did, strip.offsetBy(dx: -db.minX, dy: -db.minY))?.takeRetainedValue() else { return nil }
    let w = img.width, h = img.height; var buf = [UInt8](repeating: 0, count: w * h * 4)
    buf.withUnsafeMutableBytes { p in CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h)) }
    let sc = Double(h) / strip.height
    var best = (dev: 0, col: 0, r0: -1, r1: -1)
    for c in 0..<w {
        let lum = (0..<h).map { r -> Int in let i = (r * w + c) * 4; return Int(buf[i]) + Int(buf[i + 1]) + Int(buf[i + 2]) }
        let med = lum.sorted()[h / 2]
        var r = 0
        while r < h { if abs(lum[r] - med) > 36 { var e2 = r; while e2 + 1 < h && abs(lum[e2 + 1] - med) > 36 { e2 += 1 }
                if e2 - r > 6 && (best.r0 < 0 || r < best.r0 || (r == best.r0 && e2 - r > best.r1 - best.r0)) { best = (abs(lum[r] - med), c, r, e2) }; r = e2 + 1 } else { r += 1 } }
    }
    guard best.r0 >= 0 else { return nil }
    return (CGPoint(x: strip.minX + Double(best.col) / sc, y: strip.minY + Double(best.r0) / sc + 4), "pixels") }
if a[1] == "menus" || a[1] == "buttons" {
    let app = AXUIElementCreateApplication(pid)
    if a[1] == "menus" {   // menus <pid> [Top]: the menu bar's titles, or the items of one menu (with their submenus)
        guard let bar = axAttr(app, kAXMenuBarAttribute) else { fail("no menu bar") }
        for top in axKids(bar as! AXUIElement) {
            if a.count > 3 && axTitle(top) != a[3] { continue }
            if a.count <= 3 { print(axTitle(top)); continue }
            func dump(_ m: AXUIElement, _ ind: String) { for it in axKids(m) { let t = axTitle(it); if !t.isEmpty { print(ind + t) }
                for sub in axKids(it) where (axAttr(sub, kAXRoleAttribute) as? String) == "AXMenu" { dump(sub, ind + "  ") } } }
            for m in axKids(top) { dump(m, "") }
        }
    } else {               // buttons <pid>: every button of every window: title | description
        for w in (axAttr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [] {
            func walk(_ e: AXUIElement, _ d: Int) { guard d < 30 else { return }
                if (axAttr(e, kAXRoleAttribute) as? String) == "AXButton" { print("\(axTitle(e)) | \((axAttr(e, kAXDescriptionAttribute) as? String) ?? "")") }
                for c in axKids(e) { walk(c, d + 1) } }
            walk(w, 0) }
    }
    exit(0)
}
final class Sink: NSObject, SCStreamOutput {
    let lock = NSLock(); var prev: [UInt8] = []; var changes: [UInt64] = []
    func stream(_ s: SCStream, didOutputSampleBuffer sb: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen,
              let atts = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let att = atts.first, let raw = att[.status] as? Int, raw == SCFrameStatus.complete.rawValue,
              let pb = CMSampleBufferGetImageBuffer(sb) else { return }
        let t = (att[.displayTime] as? UInt64) ?? mach_absolute_time()
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
        // a sparse sample (every 4th pixel of every 4th row) is enough to see the view move
        var px = [UInt8](); px.reserveCapacity(w * h / 4)
        if let p = CVPixelBufferGetBaseAddress(pb)?.assumingMemoryBound(to: UInt8.self) {
            var r = 0; while r < h { var c = 0; while c < w { px.append(p[r * bpr + c * 4 + 1]); c += 4 }; r += 4 } }
        CVPixelBufferUnlockBaseAddress(pb, .readOnly)
        lock.lock(); defer { lock.unlock() }
        if prev.count == px.count { var d = 0; for i in 0..<px.count where abs(Int(px[i]) - Int(prev[i])) > 20 { d += 1 }
            if d > 3 { changes.append(t) } }
        prev = px
    }
}
func run() async {
    // keys go to the frontmost app: refuse to post unless it is this pid (never type into someone else's window)
    for _ in 0..<30 {
        if frontPid() == Int(pid) { break }
        NSRunningApplication(processIdentifier: pid)?.activate(options: [.activateAllWindows])
        try? await Task.sleep(nanoseconds: 100_000_000)
    }
    guard frontPid() == Int(pid) else {
        fail("pid \(pid) is not frontmost (\(NSWorkspace.shared.frontmostApplication?.localizedName ?? "?")); no keys posted") }
    try? await Task.sleep(nanoseconds: 300_000_000)
    guard let win = window() else { fail("no window for pid \(pid)") }
    guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true),
          let disp = content.displays.first(where: { $0.frame.contains(CGPoint(x: win.midX, y: win.midY)) }) ?? content.displays.first else { fail("no display") }
    let hz = CGDisplayCopyDisplayMode(disp.displayID)?.refreshRate ?? 60
    let c = SCStreamConfiguration()
    c.sourceRect = CGRect(x: win.minX - disp.frame.minX, y: win.minY - disp.frame.minY + 28, width: win.width, height: win.height - 28)
    c.width = Int(win.width); c.height = Int(win.height - 28)   // 1x is enough to see motion
    c.minimumFrameInterval = CMTime(value: 1, timescale: 120); c.showsCursor = false; c.queueDepth = 4
    c.pixelFormat = kCVPixelFormatType_32BGRA
    let sink = Sink()
    let stream = SCStream(filter: SCContentFilter(display: disp, excludingWindows: []), configuration: c, delegate: nil)
    try! stream.addStreamOutput(sink, type: .screen, sampleHandlerQueue: DispatchQueue(label: "f"))
    try! await stream.startCapture()
    try? await Task.sleep(nanoseconds: 400_000_000)
    if a[1] == "keys" {
        var t0: UInt64 = 0; var markNext = false; var last: UInt64 = 0
        for tok in a.dropFirst(3) {
            if tok == "mark" { markNext = true; continue }
            if tok.hasPrefix("sleep:") { try? await Task.sleep(nanoseconds: UInt64(Int(tok.dropFirst(6))!) * 1_000_000); continue }
            let t = tok.hasPrefix("text:") ? typeText(String(tok.dropFirst(5))) : tok.hasPrefix("menu:") ? pressMenu(String(tok.dropFirst(5)))
                : tok.hasPrefix("button:") ? pressButton(String(tok.dropFirst(7))) : tok.hasPrefix("click:") ? click(String(tok.dropFirst(6))) : chord(tok)
            if markNext { t0 = t; markNext = false }; last = t
            usleep(30_000)
        }
        if t0 == 0 { t0 = last }
        // ACT_CAP_MS (default 60000) caps the wait; ACT_FIRST=1 ends at the first changed frame after t0, for editors
        // that keep repainting (Zed, rhun): "last" is then that first frame too
        let env = ProcessInfo.processInfo.environment
        let capMs = Double(env["ACT_CAP_MS"] ?? "") ?? 60_000, firstOnly = env["ACT_FIRST"] == "1"
        let deadline = mach_absolute_time() + UInt64(capMs * 1e6 * Double(tb.denom) / Double(tb.numer))
        while mach_absolute_time() < deadline {
            try? await Task.sleep(nanoseconds: 100_000_000)
            sink.lock.lock(); let lc = sink.changes.last ?? 0; sink.lock.unlock()
            if firstOnly && lc > t0 { break }
            if msd(mach_absolute_time(), max(lc, t0)) > 1500 { break }
        }
        sink.lock.lock(); var ch = sink.changes.filter { $0 > t0 }; sink.lock.unlock()
        if firstOnly { ch = Array(ch.prefix(1)) }
        try? await stream.stopCapture()
        print(String(format: "%.1f\t%.1f\t%d", ch.first.map { msd($0, t0) } ?? -1, ch.last.map { msd($0, t0) } ?? -1, ch.count))
    } else {
        let start = mach_absolute_time(); var end: UInt64 = 0
        let pt = CGPoint(x: win.midX, y: win.midY)
        let saved = CGEvent(source: nil)?.location ?? pt
        guardFront()
        if a[3] == "fling" {
            CGEvent(mouseEventSource: src, mouseType: .mouseMoved, mouseCursorPosition: pt, mouseButton: .left)?.post(tap: .cghidEventTap)
            for i in 0..<180 {
                let e = CGEvent(scrollWheelEvent2Source: src, units: .pixel, wheelCount: 1, wheel1: i < 120 ? -40 : Int32(-40 * (180 - i) / 60), wheel2: 0, wheel3: 0)!
                e.location = pt   // without it the wheel events reached no view (0 frames moved)
                e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
                if i == 0 { e.setIntegerValueField(.scrollWheelEventScrollPhase, value: 1) }
                else if i < 120 { e.setIntegerValueField(.scrollWheelEventScrollPhase, value: 2) }
                else if i == 120 { e.setIntegerValueField(.scrollWheelEventScrollPhase, value: 4); e.setIntegerValueField(.scrollWheelEventMomentumPhase, value: 1) }
                else { e.setIntegerValueField(.scrollWheelEventMomentumPhase, value: i == 179 ? 3 : 2) }
                e.post(tap: .cghidEventTap); usleep(8333)
            }
        } else {
            // show overlay scrollbars first, then drag the right-edge thumb from the top to the bottom
            let e0 = CGEvent(scrollWheelEvent2Source: src, units: .pixel, wheelCount: 1, wheel1: 1, wheel2: 0, wheel3: 0)!; e0.post(tap: .cghidEventTap)
            usleep(150_000)
            usleep(250_000)
            var x = win.maxX - 6, y0 = win.minY + 90; var how = "fixed"
            if let (p, h) = thumb(win) { x = p.x; y0 = p.y; how = h }
            let y1 = win.maxY - 30
            FileHandle.standardError.write("thumb \(how) at \(Int(x)),\(Int(y0))\n".data(using: .utf8)!)
            CGEvent(mouseEventSource: src, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: x, y: y0), mouseButton: .left)?.post(tap: .cghidEventTap)
            usleep(50_000)
            CGEvent(mouseEventSource: src, mouseType: .leftMouseDown, mouseCursorPosition: CGPoint(x: x, y: y0), mouseButton: .left)?.post(tap: .cghidEventTap)
            for i in 1...180 { let y = y0 + (y1 - y0) * Double(i) / 180
                CGEvent(mouseEventSource: src, mouseType: .leftMouseDragged, mouseCursorPosition: CGPoint(x: x, y: y), mouseButton: .left)?.post(tap: .cghidEventTap)
                usleep(8333) }
            CGEvent(mouseEventSource: src, mouseType: .leftMouseUp, mouseCursorPosition: CGPoint(x: x, y: y1), mouseButton: .left)?.post(tap: .cghidEventTap)
        }
        end = mach_absolute_time()
        try? await Task.sleep(nanoseconds: 800_000_000)
        CGWarpMouseCursorPosition(saved)
        sink.lock.lock(); let ch = sink.changes.filter { $0 > start }; sink.lock.unlock()
        try? await stream.stopCapture()
        var iv: [Double] = []; for i in 1..<max(1, ch.count) { iv.append(msd(ch[i], ch[i - 1])) }
        let moving = ch.filter { $0 <= end + UInt64(200 * 1e6 * Double(tb.denom) / Double(tb.numer)) }.count
        let s = iv.sorted(); let period = 1000 / hz
        func p(_ q: Double) -> Double { s.isEmpty ? -1 : s[min(s.count - 1, Int((Double(s.count - 1) * q).rounded()))] }
        let mv = Array(iv.prefix(max(0, moving - 1)))
        let hitches = mv.filter { $0 > 1.5 * period }.count
        // display frames that passed without a new picture while the view was moving
        let dropped = mv.reduce(0) { $0 + max(0, Int(($1 / period).rounded()) - 1) }
        let span = moving > 1 ? msd(ch[moving - 1], ch[0]) : 0
        print(String(format: "%.1f\t%.1f\t%.1f\t%d\t%d\t%.0f\tdropped=%d\tmoving_frames=%d\tspan_ms=%.0f", p(0.5), p(0.95), s.last ?? -1, ch.count, hitches, hz, dropped, moving, span))
    }
    exit(0)
}
Task { await run() }
RunLoop.main.run()
