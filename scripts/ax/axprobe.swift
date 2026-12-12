// what: the outside view of a Lawh window for scripts/look-check-macos.sh, read the way VoiceOver and the window
//       server see it, from another process. Based on the tmp/win probes (axobs, axdump, wins).
//
//   axprobe check                      exit 0; 3 when this process may not use accessibility, 4 when it may not
//                                      capture the screen (System Settings > Privacy & Security)
//   axprobe tabs <pid> <n>             posts n Tabs to <pid> only; after each prints `<AXRole>|<AXTitle or AXDescription>`
//   axprobe window <pid>               `<window id> <width>x<height>` (points, frame included) of its on-screen window,
//                                      waiting up to 10 s for it
//   axprobe move <pid> <x>,<y> …       posts a plain mouse move to <pid> only at each point (points from the top left
//                                      of its window's frame, title bar included), 0.5 s apart; prints `moved <x>,<y>`
//                                      after each. The real pointer stays where it is.
//   axprobe close <pid>                presses its window's close button through accessibility, so it quits on its own
//   axprobe content <in.png> <w> <h> <out.png>   the bottom <w>x<h> points of a window capture (the content view under
//                                      the title bar) less its last 32 points, redrawn in sRGB. The window's rounded
//                                      bottom corners (24 points measured, desktop behind them) are in those 32; a
//                                      snapshot of <w>x<h> cut the same way is comparable.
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

/// The pid's on-screen normal window: its number and bounds in points; waits up to 10 s for it.
func window(_ pid: Int) -> (CGWindowID, CGRect) {
  for _ in 0..<100 {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    for w in list where (w[kCGWindowOwnerPID as String] as? Int) == pid && (w[kCGWindowLayer as String] as? Int) == 0 {
      var r = CGRect.zero
      if let b = w[kCGWindowBounds as String] { CGRectMakeWithDictionaryRepresentation(b as! CFDictionary, &r) }
      return (w[kCGWindowNumber as String] as! CGWindowID, r)
    }
    usleep(100_000)
  }
  fail("no window on screen for pid \(pid)")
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
case "move" where args.count >= 4:
  let pid = Int(args[2])!
  let (id, r) = window(pid)
  for p in args[3...] {
    let xy = p.split(separator: ",").map { Double($0)! }
    let at = CGPoint(x: r.minX + xy[0], y: r.minY + xy[1])
    let e = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: at, mouseButton: .left)!
    // The window under the point, as the window server stamps a real move: AppKit gives the event that window.
    e.setIntegerValueField(.mouseEventWindowUnderMousePointer, value: Int64(id))
    e.setIntegerValueField(.mouseEventWindowUnderMousePointerThatCanHandleThisEvent, value: Int64(id))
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
  fail("usage: axprobe check | tabs <pid> <n> | window <pid> | move <pid> <x>,<y> … | close <pid> | content <in.png> <w> <h> <out.png>", 2)
}
