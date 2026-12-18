// what: Typometer-style typing latency to the screen. Finds the largest on-screen window of PID, posts a calibration
//       key, diffs two window captures to find the line the glyph lands on, then N times: captures that line band,
//       posts one key (CGEvent, HID tap), and polls the band until more than THRESH pixels changed. Prints one TSV
//       line per sample (ms) and a summary line: "median p95 max n capture_ms". Keys are typed at the caret, so open a
//       scratch copy of the file. Capture is CGDisplayCreateImageForRect looked up with dlsym (it is hidden from the
//       macOS 15+ SDK but still works); each poll costs capture_ms, which bounds the resolution.
// use:  typeprobe <pid> [n=30] [thresh=60]       needs Screen Recording + Accessibility for the calling terminal
import AppKit
import CoreGraphics
import Foundation

let a = CommandLine.arguments
let pid = pid_t(a[1])!
let n = a.count > 2 ? Int(a[2])! : 30
let thresh = a.count > 3 ? Int(a[3])! : 60

typealias CreateForRect = @convention(c) (CGDirectDisplayID, CGRect) -> Unmanaged<CGImage>?
guard let sym = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGDisplayCreateImageForRect") else { print("no capture symbol"); exit(2) }
let createForRect = unsafeBitCast(sym, to: CreateForRect.self)
func grab(_ r: CGRect) -> [UInt8]? {
    guard let img = createForRect(CGMainDisplayID(), r)?.takeRetainedValue() else { return nil }
    let w = img.width, h = img.height
    var buf = [UInt8](repeating: 0, count: w * h * 4)
    let ok = buf.withUnsafeMutableBytes { p -> Bool in
        guard let ctx = CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h)); return true
    }
    return ok ? buf + [UInt8(truncatingIfNeeded: w), UInt8(truncatingIfNeeded: w >> 8)] : nil
}
func diff(_ x: [UInt8], _ y: [UInt8]) -> Int {
    guard x.count == y.count else { return Int.max }
    var c = 0; var i = 0
    while i + 3 < x.count - 2 { if abs(Int(x[i]) - Int(y[i])) + abs(Int(x[i+1]) - Int(y[i+1])) + abs(Int(x[i+2]) - Int(y[i+2])) > 60 { c += 1 }; i += 4 }
    return c
}
func rowsChanged(_ x: [UInt8], _ y: [UInt8], w: Int) -> (Int, Int, Int, Int)? {
    // the row with the most changed pixels, grown up and down while rows keep changing: the typed line, not the
    // title bar's dirty mark; plus the changed columns in that block
    let h = (x.count - 2) / 4 / w; var hits = [Int](repeating: 0, count: h)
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
let src = CGEventSource(stateID: .hidSystemState)
func key(_ code: CGKeyCode) {
    CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true)?.post(tap: .cghidEventTap)
    CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)?.post(tap: .cghidEventTap)
}
func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e6 }

NSRunningApplication(processIdentifier: pid)?.activate()
usleep(600_000)
guard let win = window() else { print("no window for pid \(pid)"); exit(3) }
// calibration: which rows does a typed glyph change?
let before = grab(win)!; key(7 /* x */); usleep(700_000); let after = grab(win)!
let scale = Double((Int(before[before.count - 2]) | Int(before[before.count - 1]) << 8)) / win.width
guard let (r0, r1, c0, c1) = rowsChanged(before, after, w: Int(win.width * scale)) else { print("calibration: no change seen"); exit(4) }
// the typed line, from the first changed column to 40 pt past the last: later keys land there or shift it right
let band = CGRect(x: win.minX + Double(c0) / scale - 4, y: win.minY + Double(r0) / scale - 2,
                  width: min(Double(c1 - c0) / scale + 48, 240), height: min(Double(r1 - r0 + 1) / scale + 4, 30))
var lat: [Double] = []; var cap: [Double] = []
for _ in 0..<n {
    usleep(useconds_t(150_000 + Int.random(in: 0...150_000)))
    let base = grab(band)!
    let t0 = now(); key(7)
    var seen = -1.0
    while now() - t0 < 1000 { let c0 = now(); let g = grab(band)!; cap.append(now() - c0)
        if diff(base, g) > thresh { seen = now() - t0; break } }
    lat.append(seen); print(String(format: "%.1f", seen))
}
let ok = lat.filter { $0 >= 0 }.sorted()
func pct(_ p: Double) -> Double { ok.isEmpty ? -1 : ok[min(ok.count - 1, Int((Double(ok.count - 1) * p).rounded()))] }
print(String(format: "summary\t%.1f\t%.1f\t%.1f\t%d\t%.1f\tband=%.0fx%.0f@%.0f,%.0f", pct(0.5), pct(0.95), ok.last ?? -1, ok.count,
             cap.sorted()[cap.count / 2], band.width, band.height, band.minX, band.minY))
