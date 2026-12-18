// what: fast live-resize drags on a real window, watched on the screen. Drags the bottom-right corner of <pid>'s window
//       with the real pointer (HID events, button held) in one of five gestures, while ScreenCaptureKit records a
//       band of the screen across the window at the display's rate. In each recorded frame it finds, along one row
//       halfway down the window's starting height, where the window ends and how much of its right end is still
//       unpainted (stale: the window grown before its content was drawn at the new size).
//
//   fling <pid> <gesture> <prefix>     gesture: slow (600 pt in 1.5 s), fast (600 pt in 100 ms), stop (a fling that
//                                      stops dead), shake (back and forth fast, 5 times), edge (fast, past the screens'
//                                      right edge). Writes <prefix>-mid.png (a screencapture taken mid-drag, button
//                                      held), and prints one JSON object: frames recorded, lag frames (stale over 1
//                                      pt), the widest stale strip, the ms from the last drag to the final width
//                                      drawn, and display frames in the drag with no new picture (dropped).
//
// Needs Accessibility and Screen Recording permission. Moves the real pointer and puts it back.
import AppKit
import CoreGraphics
import CoreMedia
import Foundation
import ScreenCaptureKit

func fail(_ s: String, _ code: Int32 = 1) -> Never { FileHandle.standardError.write(("fling: " + s + "\n").data(using: .utf8)!); exit(code) }

let args = CommandLine.arguments
guard args.count == 4 else { fail("usage: fling <pid> <slow|fast|stop|shake|edge> <prefix>", 2) }
let pid = Int(args[1])!, gesture = args[2], prefix = args[3]

func windowNow(_ pid: Int) -> (CGWindowID, CGRect)? {
  let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
  for w in list where (w[kCGWindowOwnerPID as String] as? Int) == pid && (w[kCGWindowLayer as String] as? Int) == 0 {
    var r = CGRect.zero
    if let b = w[kCGWindowBounds as String] { CGRectMakeWithDictionaryRepresentation(b as! CFDictionary, &r) }
    return (w[kCGWindowNumber as String] as! CGWindowID, r)
  }
  return nil
}
var found: (CGWindowID, CGRect)? = nil
for _ in 0..<50 { if let w = windowNow(pid) { if let f = found, f.1 == w.1 { break }; found = w }; usleep(200_000) }
guard let (wid, r) = found else { fail("no window for pid \(pid)") }

// The screen holding the window (CG coordinates, y down from the main screen's top).
let mainTop = NSScreen.screens.first!.frame.maxY
func cgRect(_ s: NSScreen) -> CGRect { CGRect(x: s.frame.minX, y: mainTop - s.frame.maxY, width: s.frame.width, height: s.frame.height) }
func cgVisible(_ s: NSScreen) -> CGRect { CGRect(x: s.visibleFrame.minX, y: mainTop - s.visibleFrame.maxY, width: s.visibleFrame.width, height: s.visibleFrame.height) }
guard let screen = NSScreen.screens.first(where: { cgRect($0).contains(CGPoint(x: r.midX, y: r.midY)) }) else { fail("the window is on no screen") }
let sr = cgRect(screen), vis = cgVisible(screen)
// The right edge of all the screens: an edge drag may cross onto another display, as AppKit's does, not past them all.
let outerX = NSScreen.screens.map { cgRect($0).maxX }.max()!
let scale = screen.backingScaleFactor
let refresh = Double(screen.maximumFramesPerSecond)
let corner = CGPoint(x: r.maxX - 2, y: r.maxY - 2)
// The room to the right and below, in the visible frame (off the Dock).
let room = Double(max(0, min(600, vis.maxX - corner.x - 8)))
let down = Double(max(0, min(200, vis.maxY - corner.y - 8)))
if gesture != "edge" && room < 200 { fail("only \(Int(room)) pt right of the corner; move the window left", 5) }

// Steps: (dx, dy, ms after the previous one).
var steps: [(Double, Double, Double)] = []
func line(_ from: (Double, Double), _ to: (Double, Double), ms: Double, n: Int, ease: Bool = false) {
  for k in 1...n {
    var t = Double(k) / Double(n)
    if ease { t = t * t }
    steps.append((from.0 + (to.0 - from.0) * t, from.1 + (to.1 - from.1) * t, ms / Double(n)))
  }
}
switch gesture {
case "slow": line((0, 0), (room, 0), ms: 1500, n: 90)
case "fast": line((0, 0), (room, 0), ms: 100, n: 12)
case "stop": line((0, 0), (room, 0), ms: 80, n: 10, ease: true)
case "shake":
  var at = (0.0, 0.0)
  for i in 0..<10 { let to = i % 2 == 0 ? (room, 0) : (room / 4, 0.0); line(at, to, ms: 60, n: 7); at = to }
case "edge": line((0, 0), (Double(outerX - corner.x + 300), 0), ms: 100, n: 12)
default: fail("no gesture \(gesture)", 2)
}

// Recording: a band 3 rows high across the window's row at half its starting height, from its left to the screen's
// right edge.
let rowY = r.maxY - 12
let band = CGRect(x: r.minX - sr.minX, y: rowY - sr.minY, width: sr.maxX - r.minX, height: 2)
struct Frame { var t: Double; var edge: Int; var stale: Int; var row: [UInt32] }
final class Rec: NSObject, SCStreamOutput {
  var frames: [Frame] = []
  let lock = NSLock()
  func stream(_ s: SCStream, didOutputSampleBuffer b: CMSampleBuffer, of type: SCStreamOutputType) {
    guard type == .screen, let att = CMSampleBufferGetSampleAttachmentsArray(b, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
          let st = att.first?[.status] as? Int, st == SCFrameStatus.complete.rawValue, let px = b.imageBuffer else { return }
    CVPixelBufferLockBaseAddress(px, .readOnly)
    let w = CVPixelBufferGetWidth(px)
    let base = CVPixelBufferGetBaseAddress(px)!.assumingMemoryBound(to: UInt32.self)
    let row = Array(UnsafeBufferPointer(start: base, count: w))
    CVPixelBufferUnlockBaseAddress(px, .readOnly)
    lock.lock(); frames.append(Frame(t: ProcessInfo.processInfo.systemUptime, edge: 0, stale: 0, row: row)); lock.unlock()
  }
}
let rec = Rec()
var stream: SCStream? = nil
let ready = DispatchSemaphore(value: 0)
Task {
  do {
    let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
    guard let d = content.displays.first(where: { $0.frame.contains(CGPoint(x: r.midX, y: r.midY)) }) else { fail("no display") }
    let f = SCContentFilter(display: d, excludingWindows: [])
    let c = SCStreamConfiguration()
    c.sourceRect = band
    c.width = Int(band.width * scale); c.height = Int(band.height * scale)
    c.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(refresh * 2))
    c.showsCursor = false
    c.pixelFormat = kCVPixelFormatType_32BGRA
    c.queueDepth = 8
    let s = SCStream(filter: f, configuration: c, delegate: nil)
    try s.addStreamOutput(rec, type: .screen, sampleHandlerQueue: DispatchQueue(label: "rec"))
    try await s.startCapture()
    stream = s
  } catch { fail("cannot record the screen: \(error)", 4) }
  ready.signal()
}
while ready.wait(timeout: .now()) == .timedOut { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.01)) }

let home = CGEvent(source: nil)!.location
func post(_ t: CGEventType, _ p: CGPoint) {
  CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)!.post(tap: .cghidEventTap)
}
func sleepMs(_ ms: Double) { let end = ProcessInfo.processInfo.systemUptime + ms / 1000; while ProcessInfo.processInfo.systemUptime < end { usleep(300) } }
post(.mouseMoved, corner); sleepMs(300)
post(.leftMouseDown, corner); sleepMs(300)
rec.lock.lock(); let before = rec.frames.last; rec.frames.removeAll(); rec.lock.unlock()
let t0 = ProcessInfo.processInfo.systemUptime
var last = corner
var midShot = false
for (i, s) in steps.enumerated() {
  sleepMs(s.2)
  last = CGPoint(x: corner.x + s.0, y: corner.y + s.1)
  post(.leftMouseDragged, last)
  if i == steps.count / 2 && !midShot {
    // A screencapture mid-gesture, button held: the window as it is drawn then (it runs about 100 ms, so the rest
    // of the gesture is late by that much).
    midShot = true
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    p.arguments = ["-x", "-o", "-l\(wid)", "\(prefix)-mid.png"]; try! p.run()
  }
}
let tLast = ProcessInfo.processInfo.systemUptime
sleepMs(400)
// The final width while still held, then a capture of it.
let held = windowNow(pid)?.1 ?? r
let p2 = Process(); p2.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
p2.arguments = ["-x", "-o", "-l\(wid)", "\(prefix)-held.png"]; try! p2.run(); p2.waitUntilExit()
post(.leftMouseUp, last)
sleepMs(300)
CGWarpMouseCursorPosition(home)
let done = DispatchSemaphore(value: 0)
Task { try? await stream?.stopCapture(); done.signal() }
while done.wait(timeout: .now()) == .timedOut { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.01)) }

// Analysis, along the status bar row 12 pt above the window's bottom (the gestures move only sideways, so the row
// stays in it). The content colour is the bar's, 80 pt in from the right edge before the drag; stale is the colour
// of the window not yet drawn (FLING_STALE, white by default). Walking right from the old edge over content and
// stale pixels finds the window's edge; the stale run just left of it is the strip the frame shows undrawn. Pixels
// match within 10 per channel. settle_ms: the last stale frame after the last drag.
func rgb(_ v: UInt32) -> (Int, Int, Int) { (Int((v >> 16) & 0xff), Int((v >> 8) & 0xff), Int(v & 0xff)) }
func near(_ a: UInt32, _ b: UInt32) -> Bool { let x = rgb(a), y = rgb(b); return abs(x.0 - y.0) <= 10 && abs(x.1 - y.1) <= 10 && abs(x.2 - y.2) <= 10 }
guard let b0 = before else { fail("no frame recorded before the drag", 4) }
let s = Int(scale)
let w0 = Int(r.width) * s
let content = b0.row[w0 - 80 * s]
if ProcessInfo.processInfo.environment["FLING_DEBUG"] != nil { for xp in [0, 100, 450, 880, 894, 899, 900, 901, 910] { FileHandle.standardError.write("x\(xp) \(rgb(b0.row[min(b0.row.count - 1, xp * s)]))\n".data(using: .utf8)!) }; FileHandle.standardError.write("band \(band) screen \(sr) n \(b0.row.count)\n".data(using: .utf8)!) }
let staleArg = ProcessInfo.processInfo.environment["FLING_STALE"] ?? "255,255,255"
let sv = (staleArg == "magenta" ? "255,0,255" : staleArg).split(separator: ",").map { UInt32($0)! }
let staleColour: UInt32 = (sv[0] << 16) | (sv[1] << 8) | sv[2]
// LAWH_UNDRAWN=1 paints a Lawh window's undrawn area magenta; FLING_STALE=magenta matches it in any display colour space.
func isStale(_ v: UInt32) -> Bool { if staleArg == "magenta" { let c = rgb(v); return c.0 > 170 && c.1 < 110 && c.2 > 170 }; return near(v, staleColour) }
let startX = min(w0, Int(gesture == "shake" ? r.width + (steps.map { $0.0 }.min() ?? 0) : r.width) * s) - 4 * s
var lag = 0, worst = 0, settleMs = 0.0, frames = 0
var times: [Double] = []
var trace: [String] = []
for f in rec.frames where f.t >= t0 {
  frames += 1
  times.append(f.t)
  var x = startX
  while x < f.row.count && (near(f.row[x], content) || isStale(f.row[x])) { x += 1 }
  var st = 0
  var k = x - 1
  while k >= startX && isStale(f.row[k]) && !near(f.row[k], content) { st += 1; k -= 1 }
  // Magenta is never content: count all of it, text or not between it and the old edge.
  if staleArg == "magenta" { st = f.row.filter(isStale).count }
  trace.append("\(Int((f.t - t0) * 1000)) \(x / s) \(st / s)")
  if st > s { lag += 1; worst = max(worst, st / s) }
  if st > s && f.t >= tLast { settleMs = max(settleMs, (f.t - tLast) * 1000) }
}
try? trace.joined(separator: "\n").write(toFile: "\(prefix)-trace.txt", atomically: true, encoding: .utf8)
// Dropped: display intervals during the gesture (first drag to last + one frame) with no recorded frame.
let period = 1.0 / refresh
var dropped = 0
var t = t0 + period
let inDrag = times.filter { $0 <= tLast + period }
while t <= tLast + period { if !inDrag.contains(where: { $0 > t - period && $0 <= t }) { dropped += 1 }; t += period }
print("{\"gesture\":\"\(gesture)\",\"drag_ms\":\(Int((tLast - t0) * 1000)),\"start\":\"\(Int(r.width))x\(Int(r.height))\",\"end\":\"\(Int(held.width))x\(Int(held.height))\",\"frames\":\(frames),\"lag_frames\":\(lag),\"max_stale_pt\":\(worst),\"settle_ms\":\(Int(settleMs)),\"dropped\":\(dropped),\"past_screen_pt\":\(Int(max(0, r.minX + held.width - outerX))),\"refresh\":\(Int(refresh)),\"content\":\"\(rgb(content))\"}")
// The recorded row of every frame, stacked top to bottom (6 pixels each): a stale strip shows as a white wedge
// between the content's right end and the window's edge.
do {
  let fs = rec.frames.filter { $0.t >= t0 - 0.05 }
  let w = fs.first?.row.count ?? 1, rows = 6
  if !fs.isEmpty {
    let ctx = CGContext(data: nil, width: w, height: fs.count * rows, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    let o = ctx.data!.bindMemory(to: UInt32.self, capacity: w * fs.count * rows)
    for (i, f) in fs.enumerated() { for j in 0..<rows { for x in 0..<min(w, f.row.count) { o[(i * rows + j) * w + x] = f.row[x] | 0xff000000 } } }
    let url = URL(fileURLWithPath: "\(prefix)-kymo.png") as CFURL
    if let d = CGImageDestinationCreateWithURL(url, "public.png" as CFString, 1, nil) { CGImageDestinationAddImage(d, ctx.makeImage()!, nil); CGImageDestinationFinalize(d) }
  }
}
