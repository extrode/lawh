// Renders the caret comparison from the probes' outputs (tools/caret-compare/run.sh): one strip per behavior and
// case, and caret-compare.png with all of them. Off-screen CoreGraphics bitmaps only.
//
// use: swift tools/caret-compare/render.swift <out dir> <font size>
//        reads <out>/data/{mixed,empty}-{macos,dev,015}.txt, writes <out>/<case>-<n>-<row>.png and caret-compare.png
import AppKit

let args = CommandLine.arguments
let outDir = args[1]
let size = CGFloat(Double(args[2])!)

struct Caret { var x: CGFloat; var line: Int; var half: Bool }
struct Frame { var key: String; var byte: Int; var aff: String; var carets: [Caret]; var line: Int; var x: CGFloat }

func lines(_ path: String) -> [[String]] {
    let s = try! String(contentsOfFile: path, encoding: .utf8)
    return s.split(separator: "\n").map { $0.split(separator: " ").map(String.init) }
}

/// macOS: the indicator views AppKit placed (y 0 is line 0).
func macFrames(_ c: String) -> [Frame] {
    var out: [Frame] = []
    for f in lines("\(outDir)/data/\(c)-macos.txt") {
        if f[0] == "frame" {
            out.append(Frame(key: f[2], byte: Int(f[4])!, aff: f[5], carets: [], line: 0, x: 0))
        } else if f[0] == "ind" {
            let x = CGFloat(Double(f[2])!), y = CGFloat(Double(f[3])!)
            let line = Int((y / (size * 1.1)).rounded())
            out[out.count - 1].carets.append(Caret(x: x, line: line, half: false))
            out[out.count - 1].line = line
            out[out.count - 1].x = x
        }
    }
    return out
}

/// Lawh: `mode` dev (the drawn caret), model (015 primary + secondary), painted (015 as FieldView draws it).
func lawhFrames(_ c: String, _ file: String, _ mode: String) -> [Frame] {
    var out: [Frame] = []
    for f in lines("\(outDir)/data/\(c)-\(file).txt") where f[0] == "frame" {
        let line = Int(f[4])!
        let drawn = CGFloat(Double(f[5])!)
        var fr = Frame(key: f[2], byte: Int(f[3])!, aff: f.count > 6 ? f[6] : "", carets: [], line: line, x: drawn)
        if mode == "model" {
            let p = CGFloat(Double(f[7])!), s = CGFloat(Double(f[8])!)
            fr.x = p
            fr.carets.append(Caret(x: p, line: line, half: false))
            if abs(s - p) > 1 { fr.carets.append(Caret(x: s, line: line, half: true)) }
        } else {
            fr.carets.append(Caret(x: drawn, line: line, half: false))
        }
        out.append(fr)
    }
    return out
}

// Layout.
let pad: CGFloat = 14
let lineH: CGFloat = 36
let labelW: CGFloat = 300
let headH: CGFloat = 26
let font = NSFont.systemFont(ofSize: size)
let small = NSFont.systemFont(ofSize: 12)
let smallBold = NSFont.boldSystemFont(ofSize: 13)

func ctLine(_ s: String, _ f: NSFont, _ color: NSColor = .black) -> CTLine {
    CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: color]))
}
func width(_ l: CTLine) -> CGFloat { CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil)) }

/// Draws `s` with its top-left at (x, top) in a context of height `h` (y up).
func text(_ g: CGContext, _ s: String, _ f: NSFont, at x: CGFloat, top: CGFloat, h: CGFloat, _ color: NSColor = .black) {
    let l = ctLine(s, f, color)
    g.textPosition = CGPoint(x: x, y: h - top - f.ascender)
    CTLineDraw(l, g)
}
func rect(_ g: CGContext, _ r: CGRect, h: CGFloat, _ color: NSColor) {
    g.setFillColor(color.cgColor)
    g.fill(CGRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height))
}

struct Case { var id: String; var title: String; var lines: [String]; var areaW: CGFloat }
let cases = [
    Case(id: "mixed", title: "Case A  ab + Arabic + cd (bytes: \"ab \" 0..3, Arabic word 3..11 drawn right to left, \" cd\" 11..14): 7 × → then 7 × ← from byte 0",
         lines: ["ab سلام cd"], areaW: 124),
    Case(id: "empty", title: "Case B (R4)  an Arabic line (bytes 0..8, then a line break), then an empty line (byte 9): 5 × ← then 5 × → from byte 0",
         lines: ["سلام", ""], areaW: 100),
]
let rows: [(String, String, String, String)] = [
    ("1-macos", "1  macOS NSTextView (TextKit 2)", "moveRight:/moveLeft:, caret = AppKit's", "insertion indicator view"),
    ("2-lawh-dev", "2  Lawh today (dev), mac", "TextField.handle right/left, caret at", "layout.caretX (what FieldView draws)"),
    ("3-015-model", "3  Spec 015 branch: R3 model", "primary caret = stopX(caret, affinity);", "orange half bar = other affinity"),
    ("4-015-painted", "4  Spec 015 branch: as painted", "FieldView/UiField still draw caretX(caret)", "(affinity ignored)"),
]

func frames(_ c: Case, _ row: String) -> [Frame] {
    switch row {
    case "1-macos": return macFrames(c.id)
    case "2-lawh-dev": return lawhFrames(c.id, "dev", "dev")
    case "3-015-model": return lawhFrames(c.id, "015", "model")
    default: return lawhFrames(c.id, "015", "painted")
    }
}

/// Draws one row (label + frames) at `top` of a context `h` high; `mac` is row 1, to mark differences.
func drawRow(_ g: CGContext, _ c: Case, _ row: (String, String, String, String), top: CGFloat, h: CGFloat, cellW: CGFloat, cellH: CGFloat, mac: [Frame]) {
    let fs = frames(c, row.0)
    text(g, row.1, smallBold, at: 8, top: top + 10, h: h)
    text(g, row.2, small, at: 8, top: top + 30, h: h, .darkGray)
    text(g, row.3, small, at: 8, top: top + 46, h: h, .darkGray)
    for (i, f) in fs.enumerated() {
        let x0 = labelW + CGFloat(i) * cellW
        var differs = false
        if row.0 != "1-macos" && i < mac.count {
            let m = mac[i]
            differs = m.byte != f.byte || m.line != f.line
            if c.id == "mixed" && abs(m.x - f.x) > 1 { differs = true }
        }
        rect(g, CGRect(x: x0 + 2, y: top + 2, width: cellW - 4, height: cellH - 4), h: h,
             differs ? NSColor(red: 1, green: 0.85, blue: 0.85, alpha: 1) : NSColor(white: 0.96, alpha: 1))
        // The text, each line as the behavior lays it out: AppKit right-aligns the Arabic line (natural alignment).
        for (k, s) in c.lines.enumerated() where !s.isEmpty {
            let l = ctLine(s, font)
            let off = (row.0 == "1-macos" && c.id == "empty") ? c.areaW - width(l) : 0
            g.textPosition = CGPoint(x: x0 + pad + off, y: h - (top + 8 + CGFloat(k) * lineH) - font.ascender - 2)
            CTLineDraw(l, g)
        }
        if c.id == "empty" {
            rect(g, CGRect(x: x0 + pad, y: top + 8 + lineH - 1, width: c.areaW, height: 1), h: h, NSColor(white: 0.8, alpha: 1))
        }
        for k in f.carets {
            let y = top + 8 + CGFloat(k.line) * lineH
            let ch: CGFloat = k.half ? lineH / 2 : lineH
            rect(g, CGRect(x: x0 + pad + k.x - 1, y: y + (k.half ? lineH / 2 : 0), width: 2, height: ch), h: h,
                 k.half ? NSColor.orange : NSColor(red: 0, green: 0.3, blue: 1, alpha: 1))
        }
        var label = "byte \(f.byte)"
        if f.aff != "" { label += f.aff == "upstream" ? " ↑up" : " ↓down" }
        let lc: NSColor = differs ? NSColor(red: 0.75, green: 0, blue: 0, alpha: 1) : .black
        text(g, label, small, at: x0 + 8, top: top + cellH - 22, h: h, lc)
        if c.id == "mixed" && row.0 != "1-macos" && i < mac.count && abs(mac[i].x - f.x) > 1 {
            text(g, "≠ macOS spot", small, at: x0 + 8, top: top + cellH - 38, h: h, lc)
        }
    }
}

func header(_ g: CGContext, _ c: Case, n: Int, top: CGFloat, h: CGFloat, cellW: CGFloat) {
    text(g, c.title, smallBold, at: 8, top: top + 6, h: h)
    let half = (n - 1) / 2
    let first = c.id == "mixed" ? "→" : "←", second = c.id == "mixed" ? "←" : "→"
    for i in 0..<n {
        let t = i == 0 ? "start" : (i <= half ? "\(first) \(i)" : "\(second) \(i - half)")
        text(g, t, smallBold, at: labelW + CGFloat(i) * cellW + 10, top: top + 28, h: h, .darkGray)
    }
}

func png(_ w: CGFloat, _ h: CGFloat, _ path: String, _ body: (CGContext) -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w), pixelsHigh: Int(h), bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    let g = ctx.cgContext
    g.setFillColor(NSColor.white.cgColor)
    g.fill(CGRect(x: 0, y: 0, width: w, height: h))
    body(g)
    g.flush()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let cellH: CGFloat = 2 * lineH + 56
let rowH = cellH + 4
let legend = "Blue bar: the caret drawn.  Orange half bar: spec 015's secondary caret (same byte, other affinity; computed with the branch's stopX, the branch paints none).  Red cell: byte, line or caret spot differs from macOS (row 1)."
var total: CGFloat = 0
var widest: CGFloat = 0
for c in cases {
    let n = frames(c, "1-macos").count
    let cellW = c.areaW + 2 * pad + 10
    widest = max(widest, labelW + CGFloat(n) * cellW + 10)
    total += 50 + CGFloat(rows.count) * rowH + 16
    let mac = frames(c, "1-macos")
    for r in rows {
        let h = 50 + rowH
        png(labelW + CGFloat(n) * cellW + 10, h, "\(outDir)/\(c.id)-\(r.0).png") { g in
            header(g, c, n: n, top: 0, h: h, cellW: cellW)
            drawRow(g, c, r, top: 50, h: h, cellW: cellW, cellH: cellH, mac: mac)
        }
    }
}
total += 40
png(widest, total, "\(outDir)/caret-compare.png") { g in
    var top: CGFloat = 0
    for c in cases {
        let n = frames(c, "1-macos").count
        let cellW = c.areaW + 2 * pad + 10
        let mac = frames(c, "1-macos")
        header(g, c, n: n, top: top, h: total, cellW: cellW)
        top += 50
        for r in rows {
            drawRow(g, c, r, top: top, h: total, cellW: cellW, cellH: cellH, mac: mac)
            top += rowH
        }
        top += 16
    }
    text(g, legend, small, at: 8, top: top + 8, h: total, .darkGray)
}
