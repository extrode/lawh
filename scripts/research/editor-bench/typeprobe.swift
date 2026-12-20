// what: Typometer-style typing latency to the screen, timed by ScreenCaptureKit frame display times. Locates the
//       typed line by the caret's accessibility bounds (AXBoundsForRange of the selected range); when the app gives no
//       caret bounds, by typing 10 keys and diffing two window frames (the line with the most changed pixels). Then
//       streams only that line (SCStream, sourceRect, 120 fps cap) and, N times: waits 150-300 ms, posts one key
//       (CGEvent, HID tap), and takes the first complete frame whose pixels differ from the frame before the key by
//       more than the threshold. Latency = that frame's SCStreamFrameInfo.displayTime - the post time, both mach host
//       time, so a sample is exact to the frame it appeared in (quantized by the display refresh, not by a poll).
//       The threshold is set above the caret blink, measured on the line for 1.2 s before the first key.
//       Prints one line per sample and: "summary median p95 max seen n locate refresh_hz band".
// use:  typeprobe <pid> [n=20] [key=7 (x)]       needs Screen Recording and Accessibility for the calling terminal.
//       Types into the document at the caret: open a scratch copy.
import AppKit
import ApplicationServices
import CoreMedia
import Foundation
import ScreenCaptureKit

let a = CommandLine.arguments
let pid = pid_t(a[1])!
let n = a.count > 2 ? Int(a[2])! : 20
let keyCode = CGKeyCode(a.count > 3 ? Int(a[3])! : 7)
var tb = mach_timebase_info_data_t(); mach_timebase_info(&tb)
func ms(_ ticks: UInt64) -> Double { Double(ticks) * Double(tb.numer) / Double(tb.denom) / 1e6 }
func fail(_ s: String) -> Never { print("typeprobe: \(s)"); exit(3) }

final class Sink: NSObject, SCStreamOutput {
    let lock = NSLock()
    var last: [UInt8] = []; var lastW = 0; var lastT: UInt64 = 0
    var armedAt: UInt64 = 0; var base: [UInt8] = []; var thresh = 30; var hitT: UInt64 = 0
    var watchMax = 0; var watching = false
    func stream(_ s: SCStream, didOutputSampleBuffer sb: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen,
              let atts = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let att = atts.first, let raw = att[.status] as? Int, raw == SCFrameStatus.complete.rawValue,
              let pb = CMSampleBufferGetImageBuffer(sb) else { return }
        let t = (att[.displayTime] as? UInt64) ?? mach_absolute_time()
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb), bpr = CVPixelBufferGetBytesPerRow(pb)
        var px = [UInt8](repeating: 0, count: w * h * 4)
        if let p = CVPixelBufferGetBaseAddress(pb) {
            px.withUnsafeMutableBytes { d in for r in 0..<h { memcpy(d.baseAddress! + r * w * 4, p + r * bpr, w * 4) } }
        }
        CVPixelBufferUnlockBaseAddress(pb, .readOnly)
        lock.lock(); defer { lock.unlock() }
        if watching, last.count == px.count { watchMax = max(watchMax, diff(last, px)) }
        if armedAt != 0, hitT == 0, t > armedAt, base.count == px.count, diff(base, px) > thresh { hitT = t }
        last = px; lastW = w; lastT = t
    }
}
func diff(_ x: [UInt8], _ y: [UInt8]) -> Int {
    var c = 0; var i = 0
    x.withUnsafeBufferPointer { xp in y.withUnsafeBufferPointer { yp in
        while i < xp.count { if abs(Int(xp[i]) - Int(yp[i])) + abs(Int(xp[i+1]) - Int(yp[i+1])) + abs(Int(xp[i+2]) - Int(yp[i+2])) > 60 { c += 1 }; i += 4 } } }
    return c
}
// the row block with the most changed pixels and its changed columns, in pixels
func changedBlock(_ x: [UInt8], _ y: [UInt8], w: Int) -> (Int, Int, Int, Int)? {
    let h = x.count / 4 / w; var hits = [Int](repeating: 0, count: h)
    func ch(_ r: Int, _ c: Int) -> Bool { let i = (r * w + c) * 4
        return abs(Int(x[i]) - Int(y[i])) + abs(Int(x[i+1]) - Int(y[i+1])) + abs(Int(x[i+2]) - Int(y[i+2])) > 60 }
    for r in 0..<h { for c in 0..<w where ch(r, c) { hits[r] += 1 } }
    guard let m = hits.indices.max(by: { hits[$0] < hits[$1] }), hits[m] > 0 else { return nil }
    var lo = m, hi = m; while lo > 0 && hits[lo - 1] > 0 { lo -= 1 }; while hi < h - 1 && hits[hi + 1] > 0 { hi += 1 }
    var c0 = w, c1 = 0
    for r in lo...hi { for c in 0..<w where ch(r, c) { c0 = min(c0, c); c1 = max(c1, c) } }
    return (lo, hi, c0, c1)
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
func caretRect() -> CGRect? {
    let app = AXUIElementCreateApplication(pid); var f: CFTypeRef?
    guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &f) == .success, let el = f else { return nil }
    let e = el as! AXUIElement; var r: CFTypeRef?
    guard AXUIElementCopyAttributeValue(e, kAXSelectedTextRangeAttribute as CFString, &r) == .success, let rv = r else { return nil }
    var range = CFRange(); AXValueGetValue(rv as! AXValue, .cfRange, &range)
    for len in [1, 0] {
        var q = CFRange(location: range.location, length: len); var b: CFTypeRef?
        guard let qv = AXValueCreate(.cfRange, &q),
              AXUIElementCopyParameterizedAttributeValue(e, kAXBoundsForRangeParameterizedAttribute as CFString, qv, &b) == .success,
              let bv = b else { continue }
        var rect = CGRect(); AXValueGetValue(bv as! AXValue, .cgRect, &rect)
        if rect.height > 4 && rect.height < 80 { return rect }
    }
    return nil
}
// the pid owning the frontmost normal window, from the window server (NSWorkspace is stale in a tool without an app loop)
func frontPid() -> Int {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    for w in list where (w[kCGWindowLayer as String] as? Int) == 0 { if let p = w[kCGWindowOwnerPID as String] as? Int { return p } }
    return -1
}
func guardFront() { if frontPid() != Int(pid) { print("typeprobe: pid \(pid) lost the front to pid \(frontPid()); stopped, no more keys"); exit(5) } }
let src = CGEventSource(stateID: .hidSystemState)
func key(_ code: CGKeyCode) -> UInt64 {
    guardFront()
    let d = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true), u = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)
    let t = mach_absolute_time(); d?.post(tap: .cghidEventTap); u?.post(tap: .cghidEventTap); return t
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
    guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true) else { fail("no shareable content (Screen Recording permission?)") }
    guard let disp = content.displays.first(where: { $0.frame.contains(CGPoint(x: win.midX, y: win.midY)) }) ?? content.displays.first else { fail("no display") }
    let scale = Double(CGDisplayPixelsWide(disp.displayID)) / disp.frame.width
    let hz = CGDisplayCopyDisplayMode(disp.displayID)?.refreshRate ?? 0
    let filter = SCContentFilter(display: disp, excludingWindows: [])
    func conf(_ r: CGRect) -> SCStreamConfiguration {
        let c = SCStreamConfiguration()
        c.sourceRect = CGRect(x: r.minX - disp.frame.minX, y: r.minY - disp.frame.minY, width: r.width, height: r.height)
        c.width = Int(r.width * scale); c.height = Int(r.height * scale)
        c.minimumFrameInterval = CMTime(value: 1, timescale: 120); c.showsCursor = false; c.queueDepth = 3
        c.pixelFormat = kCVPixelFormatType_32BGRA; return c
    }
    let sink = Sink()
    var band: CGRect; var how: String
    let stream: SCStream
    if let cr = caretRect(), win.insetBy(dx: -2, dy: -2).contains(cr.origin) {
        how = "ax"
        band = CGRect(x: cr.minX - 3, y: cr.minY - 1, width: min(240, win.maxX - cr.minX + 3), height: cr.height + 2)
        stream = SCStream(filter: filter, configuration: conf(band), delegate: nil)
        try! stream.addStreamOutput(sink, type: .screen, sampleHandlerQueue: DispatchQueue(label: "f"))
        try! await stream.startCapture()
    } else {
        how = "diff"
        stream = SCStream(filter: filter, configuration: conf(win), delegate: nil)
        try! stream.addStreamOutput(sink, type: .screen, sampleHandlerQueue: DispatchQueue(label: "f"))
        try! await stream.startCapture()
        try? await Task.sleep(nanoseconds: 600_000_000)
        sink.lock.lock(); let before = sink.last; let w = sink.lastW; sink.lock.unlock()
        for _ in 0..<10 { _ = key(keyCode); try? await Task.sleep(nanoseconds: 40_000_000) }
        try? await Task.sleep(nanoseconds: 800_000_000)
        sink.lock.lock(); let after = sink.last; sink.lock.unlock()
        guard before.count == after.count, w > 0, let (r0, r1, c0, c1) = changedBlock(before, after, w: w) else { fail("calibration: no change seen") }
        // the typed text starts at the block's left end (the caret was at the line start); the right end can be a
        // minimap or overview ruler on the same row, so the band runs 260 pt from the left end: the 10 calibration
        // keys plus the N sampled ones land inside it
        let x0 = win.minX + Double(c0) / scale - 2
        band = CGRect(x: x0, y: win.minY + Double(r0) / scale - 1, width: min(260, win.maxX - x0), height: min(Double(r1 - r0 + 1) / scale + 2, 40))
        _ = c1
        try! await stream.updateConfiguration(conf(band))
    }
    // caret blink: the largest frame-to-frame change on the band with no typing
    try? await Task.sleep(nanoseconds: 300_000_000)
    sink.lock.lock(); sink.watching = true; sink.lock.unlock()
    try? await Task.sleep(nanoseconds: 1_200_000_000)
    sink.lock.lock(); sink.watching = false; sink.thresh = max(30, sink.watchMax * 3 / 2 + 10); let th = sink.thresh; sink.lock.unlock()
    var lat: [Double] = []
    for _ in 0..<n {
        try? await Task.sleep(nanoseconds: UInt64(150_000_000 + Int.random(in: 0...150_000_000)))
        sink.lock.lock(); sink.base = sink.last; sink.hitT = 0; sink.armedAt = mach_absolute_time(); sink.lock.unlock()
        let t0 = key(keyCode)
        sink.lock.lock(); sink.armedAt = t0; sink.lock.unlock()
        var got = -1.0
        for _ in 0..<1000 { try? await Task.sleep(nanoseconds: 1_000_000)
            sink.lock.lock(); let h = sink.hitT; sink.lock.unlock()
            if h != 0 { got = ms(h - t0); break } }
        sink.lock.lock(); sink.armedAt = 0; sink.lock.unlock()
        lat.append(got); print(String(format: "%.2f", got))
    }
    try? await stream.stopCapture()
    let ok = lat.filter { $0 >= 0 }.sorted()
    func pct(_ p: Double) -> Double { ok.isEmpty ? -1 : ok[min(ok.count - 1, Int((Double(ok.count - 1) * p).rounded()))] }
    print(String(format: "summary\t%.1f\t%.1f\t%.1f\t%d\t%d\t%@\t%.0f\tband=%.0fx%.0f thresh=%d", pct(0.5), pct(0.95), ok.last ?? -1,
                 ok.count, n, how, hz, band.width, band.height, th))
    exit(0)
}
Task { await run() }
RunLoop.main.run()
