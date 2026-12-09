// Lawh BiDi caret demo, macOS host.
//
// Bayān 0.4.4 has no FFI, so this host owns the window, the keys and glyph drawing. Every decision about the text
// is Lawh's: for each key it runs the Lawh demo program (demo/bidi-caret/main.byn, built), which prints the runs in
// visual order with their levels, the grapheme clusters in visual order and the caret slot. This host draws each run
// with a direction override, so CoreText shapes the glyphs but does not reorder anything.
//
// usage: lawh-bidi-caret --program <path> [--snapshot <png> --keys right,right,...]

import AppKit
import CoreText

struct Frame {
    var text = ""
    var base = 0
    var runs: [(start: Int, until: Int, level: Int)] = []
    var clusters: [(start: Int, until: Int)] = []
    var slot = 0
    var byte = 0
}

enum HostError: Error, CustomStringConvertible {
    case program(String)
    case parse(String)
    var description: String {
        switch self {
        case .program(let s): return "lawh program: \(s)"
        case .parse(let s): return "frame: \(s)"
        }
    }
}

func parseFrame(_ out: String) throws -> Frame {
    var f = Frame()
    var sawCaret = false
    for line in out.split(separator: "\n", omittingEmptySubsequences: true) {
        let s = String(line)
        if s.hasPrefix("text ") { f.text = String(s.dropFirst(5)); continue }
        let p = s.split(separator: " ").map(String.init)
        func num(_ i: Int) throws -> Int {
            guard i < p.count, let v = Int(p[i]) else { throw HostError.parse("bad line: \(s)") }
            return v
        }
        switch p.first {
        case "base": f.base = try num(1)
        case "run": f.runs.append((try num(1), try num(2), try num(3)))
        case "cluster": f.clusters.append((try num(1), try num(2)))
        case "caret": f.slot = try num(1); f.byte = try num(2); sawCaret = true
        default: throw HostError.parse("unknown line: \(s)")
        }
    }
    guard sawCaret, !f.runs.isEmpty else { throw HostError.parse("no caret or no runs in:\n\(out)") }
    return f
}

func runLawh(_ program: String, slot: Int, key: String) throws -> Frame {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: program)
    p.arguments = ["--slot", String(slot), "--key", key]
    let out = Pipe(), err = Pipe()
    p.standardOutput = out
    p.standardError = err
    try p.run()
    let data = out.fileHandleForReading.readDataToEndOfFile()
    let errData = err.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    guard p.terminationStatus == 0 else {
        throw HostError.program("exit \(p.terminationStatus): \(String(decoding: errData, as: UTF8.self))")
    }
    return try parseFrame(String(decoding: data, as: UTF8.self))
}

/// One laid-out run: its CTLine, its x origin and each of its clusters' [left, right) in view coordinates.
struct PlacedRun {
    var line: CTLine
    var x: CGFloat
    var width: CGFloat
    var level: Int
}

final class LineView: NSView {
    let program: String
    var frameData: Frame
    var error: String?
    let font = NSFont.systemFont(ofSize: 44)
    let small = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)

    init(program: String, frame: Frame) {
        self.program = program
        self.frameData = frame
        super.init(frame: NSRect(x: 0, y: 0, width: 900, height: 300))
    }
    required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { true }
    override var isFlipped: Bool { true }

    func press(_ key: String) {
        do {
            frameData = try runLawh(program, slot: frameData.slot, key: key)
            error = nil
        } catch {
            self.error = "\(error)"
        }
        needsDisplay = true
    }

    override func keyDown(with event: NSEvent) {
        let cmd = event.modifierFlags.contains(.command)
        switch event.keyCode {
        case 123: press(cmd ? "home" : "left")
        case 124: press(cmd ? "end" : "right")
        case 115: press("home")
        case 119: press("end")
        default: super.keyDown(with: event)
        }
    }

    /// The UTF-8 bytes [a, b) of the frame's text as a String.
    func slice(_ a: Int, _ b: Int) -> String {
        let bytes = Array(frameData.text.utf8)
        return String(decoding: bytes[a..<b], as: UTF8.self)
    }

    /// Lays out each run in Lawh's visual order, with a direction override from its level.
    func placeRuns() -> [PlacedRun] {
        var x: CGFloat = 40
        var placed: [PlacedRun] = []
        for r in frameData.runs {
            let dir: NSWritingDirection = r.level % 2 == 1 ? .rightToLeft : .leftToRight
            let para = NSMutableParagraphStyle()
            para.baseWritingDirection = dir
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: para,
                .writingDirection: [dir.rawValue | NSWritingDirectionFormatType.override.rawValue],
            ]
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: slice(r.start, r.until), attributes: attrs))
            let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
            placed.append(PlacedRun(line: line, x: x, width: w, level: r.level))
            x += w
        }
        return placed
    }

    /// [left, right) of each cluster in visual order, from the glyphs of the run holding it.
    func clusterEdges(_ placed: [PlacedRun]) -> [(CGFloat, CGFloat)] {
        var edges: [(CGFloat, CGFloat)] = []
        for (ri, r) in frameData.runs.enumerated() {
            let pr = placed[ri]
            let text = slice(r.start, r.until)
            // UTF-16 offset within the run of each byte offset within it.
            var u16At: [Int: Int] = [0: 0]
            var b = 0, u = 0
            for ch in text.unicodeScalars {
                b += String(ch).utf8.count
                u += String(ch).utf16.count
                u16At[b] = u
            }
            // Each glyph's x range, keyed by its string index.
            var glyphs: [(idx: Int, l: CGFloat, r: CGFloat)] = []
            for run in CTLineGetGlyphRuns(pr.line) as! [CTRun] {
                let n = CTRunGetGlyphCount(run)
                var idx = [CFIndex](repeating: 0, count: n)
                var pos = [CGPoint](repeating: .zero, count: n)
                var adv = [CGSize](repeating: .zero, count: n)
                CTRunGetStringIndices(run, CFRange(location: 0, length: n), &idx)
                CTRunGetPositions(run, CFRange(location: 0, length: n), &pos)
                CTRunGetAdvances(run, CFRange(location: 0, length: n), &adv)
                for i in 0..<n { glyphs.append((idx[i], pr.x + pos[i].x, pr.x + pos[i].x + adv[i].width)) }
            }
            for c in frameData.clusters where c.start >= r.start && c.start < r.until {
                let lo = u16At[c.start - r.start] ?? 0
                let hi = u16At[min(c.until, r.until) - r.start] ?? lo
                let mine = glyphs.filter { $0.idx >= lo && $0.idx < hi }
                if let l = mine.map({ $0.l }).min(), let rr = mine.map({ $0.r }).max() {
                    edges.append((l, rr))
                } else {
                    let at = edges.last?.1 ?? pr.x
                    edges.append((at, at))
                }
            }
        }
        return edges
    }

    override func draw(_ dirty: NSRect) {
        NSColor.textBackgroundColor.setFill()
        bounds.fill()
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let placed = placeRuns()
        let edges = clusterEdges(placed)
        let baseline: CGFloat = 130

        // Run bands: even levels blue, odd levels orange, so the visual order Lawh chose is visible.
        for p in placed {
            (p.level % 2 == 1 ? NSColor.systemOrange : NSColor.systemBlue).withAlphaComponent(0.13).setFill()
            NSRect(x: p.x, y: baseline - 60, width: p.width, height: 84).fill()
            let tag = NSAttributedString(string: "L\(p.level) \(p.level % 2 == 1 ? "←" : "→")",
                                         attributes: [.font: small, .foregroundColor: NSColor.secondaryLabelColor])
            tag.draw(at: NSPoint(x: p.x + 2, y: baseline + 28))
        }

        // Glyphs: flip back for CoreText.
        ctx.saveGState()
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        for p in placed {
            ctx.textPosition = CGPoint(x: p.x, y: baseline)
            CTLineDraw(p.line, ctx)
        }
        ctx.restoreGState()

        // Caret: slot k sits on the right edge of visual cluster k-1, or the left edge of cluster 0.
        let k = frameData.slot
        let cx: CGFloat = edges.isEmpty ? 40 : (k == 0 ? edges[0].0 : edges[min(k, edges.count) - 1].1)
        NSColor.systemRed.setFill()
        NSRect(x: cx - 1, y: baseline - 52, width: 2.5, height: 66).fill()

        let info = "caret slot \(k) of \(edges.count)   logical byte \(frameData.byte)   base level \(frameData.base)"
        NSAttributedString(string: info, attributes: [.font: small, .foregroundColor: NSColor.labelColor])
            .draw(at: NSPoint(x: 40, y: 200))
        let help = "← → move by grapheme (visual)   Home/End or ⌘←/⌘→   order, levels and caret: Lawh kit.ui.text"
        NSAttributedString(string: help, attributes: [.font: small, .foregroundColor: NSColor.secondaryLabelColor])
            .draw(at: NSPoint(x: 40, y: 224))
        if let e = error {
            NSAttributedString(string: e, attributes: [.font: small, .foregroundColor: NSColor.systemRed])
                .draw(at: NSPoint(x: 40, y: 250))
        }
    }

    func snapshot(to path: String) throws {
        let rep = bitmapImageRepForCachingDisplay(in: bounds)!
        cacheDisplay(in: bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else { throw HostError.program("png") }
        try png.write(to: URL(fileURLWithPath: path))
    }
}

func arg(_ name: String) -> String? {
    let a = CommandLine.arguments
    guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
    return a[i + 1]
}

guard let program = arg("--program") else {
    FileHandle.standardError.write("usage: lawh-bidi-caret --program <path> [--snapshot <png> --keys k1,k2,...]\n".data(using: .utf8)!)
    exit(2)
}

let first: Frame
do {
    first = try runLawh(program, slot: 0, key: "none")
} catch {
    FileHandle.standardError.write("\(error)\n".data(using: .utf8)!)
    exit(1)
}

let app = NSApplication.shared
let view = LineView(program: program, frame: first)

if let png = arg("--snapshot") {
    view.appearance = NSAppearance(named: .aqua)
    for k in (arg("--keys") ?? "").split(separator: ",") { view.press(String(k)) }
    if let e = view.error { FileHandle.standardError.write("\(e)\n".data(using: .utf8)!); exit(1) }
    do { try view.snapshot(to: png) } catch { FileHandle.standardError.write("\(error)\n".data(using: .utf8)!); exit(1) }
    print("caret slot \(view.frameData.slot) byte \(view.frameData.byte) -> \(png)")
    exit(0)
}

app.setActivationPolicy(.regular)
let window = NSWindow(contentRect: view.frame, styleMask: [.titled, .closable, .miniaturizable],
                      backing: .buffered, defer: false)
window.title = "Lawh — BiDi caret demo"
window.contentView = view
window.center()
window.makeKeyAndOrderFront(nil)
window.makeFirstResponder(view)

final class Delegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
let delegate = Delegate()
app.delegate = delegate
app.activate(ignoringOtherApps: true)
app.run()
