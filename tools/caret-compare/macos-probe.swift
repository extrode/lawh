// Caret probe for docs/assets/research/caret-compare-2026-12-19 (macOS native): an NSTextView (TextKit 2, as
// AppKit makes it) in a borderless window that is never ordered front, driven by sending moveRight:/moveLeft:
// directly (no events). After each step it prints the selection (UTF-16 and UTF-8 byte offset), the selection
// affinity, and the frame of every NSTextInsertionIndicator AppKit placed (the caret views, so a split caret shows
// as two), relative to the start of the text line. No window reaches the screen, no input is posted.
//
// use: swift tools/caret-compare/macos-probe.swift <size> <mixed|empty> [<view width>]
//        prints `width <px>`, then `frame <i> <key> <utf16> <byte> <affinity> <x>[,<x>...]` (indicator x's, the
//        caret's center, left to right) and `ind <i> <x> <y> <w> <h>` per indicator.
import AppKit

final class KeyWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var canBecomeKey: Bool { true }
}

let args = CommandLine.arguments
guard args.count >= 3, let size = Double(args[1]) else {
    FileHandle.standardError.write("use: macos-probe.swift <size> <mixed|empty>\n".data(using: .utf8)!)
    exit(2)
}
let mixed = args[2] == "mixed"
let viewWidth = args.count > 3 ? Double(args[3]) ?? 600 : 600
let text = mixed ? "ab سلام cd" : "سلام\n"
_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)

let window = KeyWindow(contentRect: NSRect(x: -10000, y: -10000, width: 600, height: 200),
                       styleMask: [.borderless], backing: .buffered, defer: false)
let tv = NSTextView(frame: NSRect(x: 0, y: 0, width: viewWidth, height: 200))
tv.font = NSFont.systemFont(ofSize: size)
tv.string = text
tv.textContainerInset = .zero
tv.textContainer?.lineFragmentPadding = 0
window.contentView = tv
window.makeFirstResponder(tv)
tv.setSelectedRange(NSRange(location: 0, length: 0))

func byteOffset(_ u16: Int) -> Int {
    let s = text as NSString
    return s.substring(to: u16).utf8.count
}

func indicators(_ v: NSView) -> [NSView] {
    var out: [NSView] = []
    for s in v.subviews {
        if String(describing: type(of: s)).contains("InsertionIndicator") { out.append(s) }
        out += indicators(s)
    }
    return out
}

func settle() {
    tv.displayIfNeeded()
    window.displayIfNeeded()
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))
}

let origin = tv.textContainerOrigin
print("width \(tv.attributedString().size().width)")
print("textkit \(tv.textLayoutManager != nil ? 2 : 1)")
let n = mixed ? 7 : 5
let keys = Array(repeating: mixed ? "right" : "left", count: n) + Array(repeating: mixed ? "left" : "right", count: n)
for i in 0...keys.count {
    if i > 0 {
        tv.doCommand(by: keys[i - 1] == "right" ? #selector(NSResponder.moveRight(_:)) : #selector(NSResponder.moveLeft(_:)))
    }
    settle()
    let r = tv.selectedRange()
    let aff = tv.selectionAffinity == .upstream ? "upstream" : "downstream"
    let inds = indicators(tv).filter { !$0.isHidden && $0.alphaValue > 0 }
    let xs = inds.map { $0.frame.midX - origin.x }.sorted()
    print("frame \(i) \(i == 0 ? "start" : keys[i - 1]) \(r.location) \(byteOffset(r.location)) \(aff) \(xs.map { String(format: "%.2f", $0) }.joined(separator: ","))")
    for v in inds {
        let f = v.frame
        print("ind \(i) \(String(format: "%.2f %.2f %.2f %.2f", f.minX - origin.x, f.minY - origin.y, f.width, f.height)) \(type(of: v))")
    }
}
