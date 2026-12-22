// what: the outside view of a Lawh window for scripts/look-check-macos.sh, read the way VoiceOver and the window
//       server see it, from another process. Based on the tmp/win probes (axobs, axdump, wins).
//
//   axprobe check                      exit 0; 3 when this process may not use accessibility, 4 when it may not
//                                      capture the screen (System Settings > Privacy & Security)
//   axprobe tabs <pid> <n>             posts n Tabs to <pid> only; after each prints `<AXRole>|<AXTitle or AXDescription>`
//   axprobe window <pid>               `<window id> <width>x<height>` (points, frame included) of its on-screen window,
//                                      waiting up to 10 s for it and for its bounds to settle
//   axprobe move <pid> <x>,<y> …       posts a plain mouse move to <pid> only at each point (points from the top left
//                                      of its window's frame, title bar included), 0.5 s apart; prints `moved <x>,<y>`
//                                      after each. The real pointer stays where it is.
//   axprobe move-plain <pid> <x>,<y> … the same moves without the stamp a driven window takes them by: the real
//                                      pointer's, which it must drop
//   axprobe close <pid>                presses its window's close button through accessibility, so it quits on its own
//   axprobe crop <in.png> <x> <y> <w> <h> <ow> <oh> <out.png>   pixels <x>,<y> (top left) <w>x<h> of <in.png>, drawn
//                                      at <ow>x<oh> in sRGB (scaled down to a golden's size)
//   axprobe drag <pid> <prefix> <dx>,<dy> …   drags its window's bottom-right corner with the real pointer (HID events)
//                                      by each offset in turn, from where it started; holds 0.1 s at each and captures
//                                      the window (`screencapture -l`) to <prefix>-<n>.png; then releases and puts the
//                                      pointer back. Refuses (exit 5) when the corner is not this window's, or the drag
//                                      would reach the Dock or the menu bar: it would go to another app.
//   axprobe pixel <in.png> <dx> <dy>  `<r> <g> <b>` (sRGB) of the pixel <dx>,<dy> pixels left of and above <in.png>'s
//                                      bottom-right corner
//   axprobe shrink <in.png> <x> <y> <w> <h> <f> <out.png>   pixels <x>,<y> (top left) <w>x<h> of <in.png> in sRGB,
//                                      each <f>x<f> block averaged into one pixel (a 2x snapshot at a half-scale
//                                      golden's size: f 4)
//   axprobe text <pid> small|big       asks the text view of demo/text-ax everything an assistive app does and checks the
//                                      answers, exact inside the mirror and after a miss outside it (`big`, 200 MB);
//                                      then sets its selection. Prints one line per check; exit 1 when one is wrong
//   axprobe content <in.png> <w> <h> <out.png>   the bottom <w>x<h> points of a window capture (the content view under
//                                      the title bar) less its last 32 points, redrawn in sRGB. The window's rounded
//                                      bottom corners (24 points measured, desktop behind them) are in those 32; a
//                                      snapshot of <w>x<h> cut the same way is comparable.
import AppKit
import ApplicationServices
import CoreGraphics
import Foundation
import ImageIO

func fail(_ s: String, _ code: Int32 = 1) -> Never { FileHandle.standardError.write(("axprobe: " + s + "\n").data(using: .utf8)!); exit(code) }
func attr(_ e: AXUIElement, _ a: String) -> AnyObject? { var v: AnyObject?; AXUIElementCopyAttributeValue(e, a as CFString, &v); return v }
func spin(_ s: Double) { CFRunLoopRunInMode(.defaultMode, s, false) }

/// `role|name` of the element the app has focused, `none` when it has none.
func focused(_ app: AXUIElement) -> String {
  guard let f = attr(app, kAXFocusedUIElementAttribute) else { return "none" }
  let e = f as! AXUIElement
  let role = attr(e, kAXRoleAttribute) as? String ?? "?"
  var name = attr(e, kAXTitleAttribute) as? String ?? ""
  if name == "" { name = attr(e, kAXDescriptionAttribute) as? String ?? "" }
  return "\(role)|\(name)"
}

/// The pid's on-screen normal window: its number and bounds in points; waits up to 10 s for it, and for its bounds to
/// hold still for 0.2 s (a plain window zooms in as it opens).
func window(_ pid: Int) -> (CGWindowID, CGRect) {
  var last: (CGWindowID, CGRect)? = nil
  for _ in 0..<100 {
    if let w = windowNow(pid) {
      if let l = last, l.0 == w.0, l.1 == w.1 { return w }
      last = w
    }
    usleep(200_000)
  }
  if let l = last { return l }
  fail("no window on screen for pid \(pid)")
}

/// The pid's on-screen normal window now: its number and bounds in points; nil when it has none.
func windowNow(_ pid: Int) -> (CGWindowID, CGRect)? {
  let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
  for w in list where (w[kCGWindowOwnerPID as String] as? Int) == pid && (w[kCGWindowLayer as String] as? Int) == 0 {
    var r = CGRect.zero
    if let b = w[kCGWindowBounds as String] { CGRectMakeWithDictionaryRepresentation(b as! CFDictionary, &r) }
    return (w[kCGWindowNumber as String] as! CGWindowID, r)
  }
  return nil
}

func readPNG(_ path: String) -> CGImage {
  guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
        let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fail("cannot read \(path)") }
  return img
}

/// Writes `img` redrawn into sRGB (the snapshot's colour space; a capture is in the display's).
func writePNG(_ img: CGImage, _ path: String) {
  let cs = CGColorSpace(name: CGColorSpace.sRGB)!
  let ctx = CGContext(data: nil, width: img.width, height: img.height, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(img, in: CGRect(x: 0, y: 0, width: img.width, height: img.height))
  guard let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { fail("cannot write \(path)") }
  CGImageDestinationAddImage(dst, ctx.makeImage()!, nil)
  guard CGImageDestinationFinalize(dst) else { fail("cannot write \(path)") }
}

let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "" {
case "text" where args.count == 4:
  let app = AXUIElementCreateApplication(pid_t(args[2])!), big = args[3] == "big"
  func area(_ e: AXUIElement, _ depth: Int = 0) -> AXUIElement? {
    if attr(e, kAXRoleAttribute) as? String == kAXTextAreaRole { return e }
    if depth > 12 { return nil }
    for c in attr(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] { if let f = area(c, depth + 1) { return f } }
    return nil
  }
  var found: AXUIElement? = nil
  for _ in 0..<50 { found = area(app); if found != nil { break }; spin(0.2) }
  guard let e = found else { fail("no AXTextArea in pid \(args[2])") }
  func ask(_ a: String, _ p: AnyObject) -> AnyObject? { var v: AnyObject?; AXUIElementCopyParameterizedAttributeValue(e, a as CFString, p, &v); return v }
  func value(_ at: Int, _ n: Int) -> AXValue { var r = CFRange(location: at, length: n); return AXValueCreate(.cfRange, &r)! }
  func range(_ v: AnyObject?) -> String {
    guard let v = v, CFGetTypeID(v) == AXValueGetTypeID() else { return "none" }
    var r = CFRange(); AXValueGetValue(v as! AXValue, .cfRange, &r); return "\(r.location)+\(r.length)"
  }
  func string(_ at: Int, _ n: Int) -> String { ask(kAXStringForRangeParameterizedAttribute, value(at, n)) as? String ?? "none" }
  func count() -> Int { attr(e, kAXNumberOfCharactersAttribute) as? Int ?? -1 }
  func line(_ at: Int) -> Int { ask(kAXLineForIndexParameterizedAttribute, at as NSNumber) as? Int ?? -1 }
  var wrong = 0
  /// Waits up to 5 s for `got` to be `want`: a first ask or a miss is answered a frame later.
  func same(_ what: String, _ want: String, _ got: () -> String) {
    var g = got(); let t = Date()
    while g != want && Date().timeIntervalSince(t) < 5 { spin(0.05); g = got() }
    print(g == want ? "ok    \(what): \(g.debugDescription)" : "WRONG \(what): \(g.debugDescription), wanted \(want.debugDescription)")
    if g != want { wrong += 1 }
  }
  func bounds(_ at: Int, _ n: Int) -> CGRect {
    guard let v = ask(kAXBoundsForRangeParameterizedAttribute, value(at, n)), CFGetTypeID(v) == AXValueGetTypeID() else { return .zero }
    var r = CGRect.zero; AXValueGetValue(v as! AXValue, .cgRect, &r); return r
  }
  let own = { () -> CGRect in
    var p = CGPoint.zero, s = CGSize.zero
    if let v = attr(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
    if let v = attr(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
    return CGRect(origin: p, size: s)
  }()
  /// A row on screen is a box inside the view, and the point in its middle is in the row (part of a row gives the row's box).
  func box(_ what: String, _ at: Int, _ n: Int) {
    same("\(what) bounds in the view, and back by position", "yes") {
      let b = bounds(at, n)
      if b.width <= 0 || b.height <= 0 || !own.insetBy(dx: -1, dy: -1).contains(b) { return "\(b) in \(own)" }
      var m = CGPoint(x: b.midX, y: b.midY)
      guard let v = ask(kAXRangeForPositionParameterizedAttribute, AXValueCreate(.cgPoint, &m)!) else { return "no range" }
      var r = CFRange(); AXValueGetValue(v as! AXValue, .cfRange, &r)
      return r.location >= at && r.location < at + n ? "yes" : "\(r.location)+\(r.length)"
    }
  }
  if big {
    same("length", "200000000") { String(count()) }
    same("string inside", "0000000003:") { string(300, 11) }
    same("line for index inside", "3") { String(line(350)) }
    same("range for line inside", "300+100") { range(ask(kAXRangeForLineParameterizedAttribute, 3 as NSNumber)) }
    box("line 3", 300, 100)
    same("string outside", "0001000000:") { string(100_000_000, 11) }
    same("line for index outside", "1000000") { String(line(100_000_050)) }
    same("range for line outside", "100000000+100") { range(ask(kAXRangeForLineParameterizedAttribute, 1_000_000 as NSNumber)) }
    same("string at the end", "0001999999:") { string(199_999_900, 11) }
  } else {
    let text = "ab 😀 é\nسلام عليكم\n\nlast line"
    same("value", text) { attr(e, kAXValueAttribute) as? String ?? "none" }
    same("length", String((text as NSString).length)) { String(count()) }
    same("string", "سلام") { string(8, 4) }
    same("line for index", "1") { String(line(9)) }
    same("range for line", "8+11") { range(ask(kAXRangeForLineParameterizedAttribute, 1 as NSNumber)) }
    same("the emoji is one character", "3+2") { range(ask(kAXRangeForIndexParameterizedAttribute, 4 as NSNumber)) }
    box("line 0", 0, 8)
  }
  var settable = DarwinBoolean(false)
  AXUIElementIsAttributeSettable(e, kAXSelectedTextRangeAttribute as CFString, &settable)
  same("selection settable", "true") { String(settable.boolValue) }
  AXUIElementIsAttributeSettable(e, kAXValueAttribute as CFString, &settable)
  same("value settable", "false") { String(settable.boolValue) }
  let at = big ? 199_999_900 : 8
  AXUIElementSetAttributeValue(e, kAXSelectedTextRangeAttribute as CFString, value(at, 4))
  same("selection set", "\(at)+4") { range(attr(e, kAXSelectedTextRangeAttribute)) }
  same("selected text", big ? "0001" : "سلام") { attr(e, kAXSelectedTextAttribute) as? String ?? "none" }
  var names: CFArray?
  AXUIElementCopyActionNames(e, &names)
  same("no press action", "true") { String(!((names as? [String]) ?? []).contains(kAXPressAction)) }
  exit(wrong == 0 ? 0 : 1)
case "check":
  if !AXIsProcessTrusted() { fail("no accessibility permission for this terminal", 3) }
  if !CGPreflightScreenCaptureAccess() { fail("no screen recording permission for this terminal", 4) }
case "tabs" where args.count == 4:
  let pid = pid_t(args[2])!, n = Int(args[3])!
  let app = AXUIElementCreateApplication(pid)
  // The focus changes are awaited through an observer: each Tab waits for its notification, at most 2 s.
  var changed = false
  var obs: AXObserver?
  guard AXObserverCreate(pid, { _, _, _, ctx in ctx!.assumingMemoryBound(to: Bool.self).pointee = true }, &obs) == .success else { fail("no observer for pid \(pid)") }
  withUnsafeMutablePointer(to: &changed) { p in
    AXObserverAddNotification(obs!, app, kAXFocusedUIElementChangedNotification as CFString, p)
    CFRunLoopAddSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(obs!), .defaultMode)
    spin(0.5)
    // Posted keys reach only the active app's key window: wait (at most 5 s) until the app is frontmost, or a launch
    // that activates late (another app was activating) loses the first Tabs and the walk starts on the window.
    var waitedFront = 0.0
    func front() -> Bool {
      var v: CFTypeRef?
      return AXUIElementCopyAttributeValue(app, kAXFrontmostAttribute as CFString, &v) == .success && (v as? Bool) == true
    }
    while !front() && waitedFront < 5.0 { spin(0.05); waitedFront += 0.05 }
    if !front() { FileHandle.standardError.write("axprobe tabs: pid \(pid) is not frontmost after 5 s\n".data(using: .utf8)!) }
    for _ in 0..<n {
      p.pointee = false
      CGEvent(keyboardEventSource: nil, virtualKey: 48, keyDown: true)!.postToPid(pid)
      CGEvent(keyboardEventSource: nil, virtualKey: 48, keyDown: false)!.postToPid(pid)
      var waited = 0.0
      while !p.pointee && waited < 2.0 { spin(0.05); waited += 0.05 }
      spin(0.1)
      print(focused(app))
    }
  }
case "window" where args.count == 3:
  let (id, r) = window(Int(args[2])!)
  print("\(id) \(Int(r.width))x\(Int(r.height))")
case "move" where args.count >= 4, "move-plain" where args.count >= 4:
  let plain = args[1] == "move-plain"
  let pid = Int(args[2])!
  let (id, r) = window(pid)
  for p in args[3...] {
    let xy = p.split(separator: ",").map { Double($0)! }
    let at = CGPoint(x: r.minX + xy[0], y: r.minY + xy[1])
    let e = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: at, mouseButton: .left)!
    // The window under the point, as the window server stamps a real move: AppKit gives the event that window.
    e.setIntegerValueField(.mouseEventWindowUnderMousePointer, value: Int64(id))
    e.setIntegerValueField(.mouseEventWindowUnderMousePointerThatCanHandleThisEvent, value: Int64(id))
    // A driven window takes no plain move but one stamped this way (appkit.byn `probeStamp`, ASCII "lawh"); `move-plain`
    // posts the moves unstamped, as the real pointer's, which such a window must drop.
    if !plain { e.setIntegerValueField(.eventSourceUserData, value: 1818326888) }
    e.postToPid(pid_t(pid))
    spin(0.5)
    print("moved \(p)")
    fflush(stdout)
  }
case "close" where args.count == 3:
  let app = AXUIElementCreateApplication(pid_t(args[2])!)
  guard let w = attr(app, kAXMainWindowAttribute) ?? (attr(app, kAXWindowsAttribute) as? [AXUIElement])?.first,
        let b = attr(w as! AXUIElement, kAXCloseButtonAttribute) else { fail("no close button for pid \(args[2])") }
  guard AXUIElementPerformAction(b as! AXUIElement, kAXPressAction as CFString) == .success else { fail("cannot press the close button of pid \(args[2])") }
case "crop" where args.count == 10:
  let img = readPNG(args[2])
  let n = args[3...8].map { Int($0)! }
  guard let c = img.cropping(to: CGRect(x: n[0], y: n[1], width: n[2], height: n[3])), c.width == n[2], c.height == n[3] else { fail("\(args[2]) is \(img.width)x\(img.height) px: no \(n[2])x\(n[3]) at \(n[0]),\(n[1])") }
  let cs = CGColorSpace(name: CGColorSpace.sRGB)!
  let ctx = CGContext(data: nil, width: n[4], height: n[5], bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.interpolationQuality = .high
  ctx.draw(c, in: CGRect(x: 0, y: 0, width: n[4], height: n[5]))
  writePNG(ctx.makeImage()!, args[9])
case "drag" where args.count >= 5:
  let pid = Int(args[2])!
  let (id, r) = window(pid)
  let corner = CGPoint(x: r.maxX - 2, y: r.maxY - 2)
  // The corner and every point the drag goes to must be off the Dock and the menu bar: in a screen's visible frame
  // (AppKit's, origin bottom left of the main screen).
  let top = NSScreen.screens.first!.frame.maxY
  for p in [CGPoint(x: 0, y: 0)] + args[4...].map({ o -> CGPoint in let d = o.split(separator: ",").map { Double($0)! }; return CGPoint(x: d[0], y: d[1]) }) {
    let at = NSPoint(x: corner.x + p.x, y: top - (corner.y + p.y))
    if !NSScreen.screens.contains(where: { $0.visibleFrame.contains(at) }) { fail("\(Int(corner.x + p.x)),\(Int(corner.y + p.y)) is off the screens' visible frames (the Dock, the menu bar)", 5) }
  }
  // The front-most window under the corner must be this one (the on-screen list is front to back); the Dock's
  // screen-wide window takes no click off the Dock, which the visible frame leaves out.
  let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
  for w in list where (w[kCGWindowOwnerName as String] as? String) != "Dock" {
    var b = CGRect.zero
    if let d = w[kCGWindowBounds as String] { CGRectMakeWithDictionaryRepresentation(d as! CFDictionary, &b) }
    guard b.contains(corner), (w[kCGWindowAlpha as String] as? Double ?? 1) > 0 else { continue }
    if (w[kCGWindowNumber as String] as! CGWindowID) != id { fail("window \(w[kCGWindowNumber as String]!) of \(w[kCGWindowOwnerName as String] ?? "?") is over the corner", 5) }
    break
  }
  let home = CGEvent(source: nil)!.location
  func post(_ t: CGEventType, _ p: CGPoint) {
    CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)!.post(tap: .cghidEventTap)
  }
  post(.mouseMoved, corner)
  usleep(300_000)
  post(.leftMouseDown, corner)
  usleep(300_000)
  var at = corner
  for (i, o) in args[4...].enumerated() {
    let d = o.split(separator: ",").map { Double($0)! }
    let to = CGPoint(x: corner.x + d[0], y: corner.y + d[1])
    for k in 1...10 {
      post(.leftMouseDragged, CGPoint(x: at.x + (to.x - at.x) * Double(k) / 10, y: at.y + (to.y - at.y) * Double(k) / 10))
      usleep(20_000)
    }
    at = to
    usleep(100_000)
    let shot = Process()
    shot.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    shot.arguments = ["-x", "-o", "-l\(id)", "\(args[3])-\(i + 1).png"]
    try! shot.run()
    shot.waitUntilExit()
    print("captured \(i + 1) \(o)")
  }
  post(.leftMouseUp, at)
  usleep(200_000)
  CGWarpMouseCursorPosition(home)
case "pixel" where args.count == 5:
  let img = readPNG(args[2])
  let x = img.width - 1 - Int(args[3])!, y = img.height - 1 - Int(args[4])!
  guard x >= 0, y >= 0, let c = img.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)) else { fail("\(args[2]) is \(img.width)x\(img.height) px: no pixel \(args[3]),\(args[4]) from its bottom right") }
  let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(c, in: CGRect(x: 0, y: 0, width: 1, height: 1))
  let o = ctx.data!.bindMemory(to: UInt8.self, capacity: 4)
  print("\(o[0]) \(o[1]) \(o[2])")
case "shrink" where args.count == 9:
  let img = readPNG(args[2])
  let n = args[3...7].map { Int($0)! }
  let f = n[4]
  guard let c = img.cropping(to: CGRect(x: n[0], y: n[1], width: n[2], height: n[3])), c.width == n[2], c.height == n[3], n[2] % f == 0, n[3] % f == 0 else { fail("\(args[2]) is \(img.width)x\(img.height) px: no \(n[2])x\(n[3]) at \(n[0]),\(n[1]) in blocks of \(f)") }
  let cs = CGColorSpace(name: CGColorSpace.sRGB)!
  let src = CGContext(data: nil, width: n[2], height: n[3], bitsPerComponent: 8, bytesPerRow: n[2] * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  src.draw(c, in: CGRect(x: 0, y: 0, width: n[2], height: n[3]))
  let ow = n[2] / f, oh = n[3] / f
  let dst = CGContext(data: nil, width: ow, height: oh, bitsPerComponent: 8, bytesPerRow: ow * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let i = src.data!.bindMemory(to: UInt8.self, capacity: n[2] * n[3] * 4)
  let o = dst.data!.bindMemory(to: UInt8.self, capacity: ow * oh * 4)
  for y in 0..<oh { for x in 0..<ow { for k in 0..<4 {
    var sum = 0
    for j in 0..<f { for b in 0..<f { sum += Int(i[((y * f + j) * n[2] + x * f + b) * 4 + k]) } }
    o[(y * ow + x) * 4 + k] = UInt8((sum + f * f / 2) / (f * f))
  } } }
  writePNG(dst.makeImage()!, args[8])
case "content" where args.count == 6:
  // A window capture (`screencapture -l<id> -o`) is the title bar over the content view: the bottom <w>x<h> points.
  let img = readPNG(args[2])
  let w = Double(args[3])!, h = Double(args[4])!
  let s = Double(img.width) / w
  let ch = Int((h * s).rounded())
  let corner = Int((32 * s).rounded())
  guard ch <= img.height, ch > corner, let c = img.cropping(to: CGRect(x: 0, y: img.height - ch, width: img.width, height: ch - corner)) else { fail("\(args[2]) is \(img.width)x\(img.height) px, not a \(args[3]) points wide window with \(args[4]) of content") }
  writePNG(c, args[5])
default:
  fail("usage: axprobe check | tabs <pid> <n> | window <pid> | move <pid> <x>,<y> … | close <pid> | crop <in.png> <x> <y> <w> <h> <ow> <oh> <out.png> | drag <pid> <prefix> <dx>,<dy> … | pixel <in.png> <dx> <dy> | shrink <in.png> <x> <y> <w> <h> <f> <out.png> | content <in.png> <w> <h> <out.png>", 2)
}
