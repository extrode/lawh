// Lawh macOS host: a TEMPORARY STAND-IN until Bayān FFI can emit calls (work/todo.md; coordination board line
// lawh → bayan FFI). Thin by rule (docs/architecture/001-platform-boundary.md): a window, a surface, input events,
// and CoreText shaping and glyph drawing. No layout, text or widget logic: the Lawh program decides where every
// glyph and rectangle goes and this host executes it.
//
// The Lawh program (demo/bidi-caret/main.byn, built) runs as a child. Its stdout carries kit.platform calls
// (shape, fill, draw, present, next), its stdin the replies and events; its stderr goes to this host's stderr.
// The first error is fatal: a line this host cannot parse, an unknown font handle, or the child exiting without
// being sent `quit` exits 1; a child exiting with a status other than 0 exits with that status.
//
// usage: lawh-bidi-caret --program <path> [--size WxH] [--title <text>] [--snapshot <png> --keys k1,k2,...] [-- program arguments]
//   --size: the window (and snapshot) size in points, 900x240 when absent.
//   keys: left right up down home end cmd-left cmd-right, each also as shift-<key>, backspace delete cmd-z shift-cmd-z, text:<hex UTF-8>.
//   The snapshot is the last frame presented before the program asks for an event and none is left.
//   lawh-bidi-caret --shape <size> <0|1> <text> prints the reply to that `shape` call (scripts/host-check.sh).

import AppKit
import CoreText

func fail(_ message: String) -> Never {
    FileHandle.standardError.write("lawh-host: \(message)\n".data(using: .utf8)!)
    if let child = host?.child, child.isRunning { child.terminate() }
    exit(1)
}

enum Command {
    case fill(CGRect, CGColor)
    case glyphs(CTFont, [CGGlyph], [CGPoint], CGColor, CGAffineTransform?)
}

func color(_ hex: String) -> CGColor {
    guard hex.count == 8, let v = UInt32(hex, radix: 16) else { fail("bad color `\(hex)`") }
    func c(_ shift: UInt32) -> CGFloat { CGFloat((v >> shift) & 0xff) / 255 }
    return CGColor(srgbRed: c(24), green: c(16), blue: c(8), alpha: c(0))
}

func number(_ s: Substring) -> CGFloat {
    guard let d = Double(s), d.isFinite else { fail("bad number `\(s)`") }
    return CGFloat(d)
}

/// Shapes `text` as one run at `size`, forced to one direction. Glyphs left to right: font handle, glyph, advance,
/// offset from the pen (dx, dy up), UTF-8 byte offset of the glyph's first character.
final class Shaper {
    var fonts: [CTFont] = []

    func handle(_ font: CTFont) -> Int {
        if let i = fonts.firstIndex(where: { CFEqual($0, font) }) { return i }
        fonts.append(font)
        return fonts.count - 1
    }

    func shape(_ text: String, size: CGFloat, rtl: Bool) -> [(Int, CGGlyph, CGFloat, CGFloat, CGFloat, Int)] {
        let base = CTFontCreateUIFontForLanguage(.system, size, nil)!
        let attributed = NSAttributedString(string: text, attributes: [.font: base])
        let options = [kCTTypesetterOptionForcedEmbeddingLevel: NSNumber(value: rtl ? 1 : 0)] as CFDictionary
        let typesetter = CTTypesetterCreateWithAttributedStringAndOptions(attributed, options)!
        let line = CTTypesetterCreateLine(typesetter, CFRange(location: 0, length: 0))
        // UTF-16 index -> UTF-8 byte offset.
        var byteAt: [Int] = []
        var bytes = 0
        for scalar in text.unicodeScalars {
            for _ in 0..<scalar.utf16.count { byteAt.append(bytes) }
            bytes += scalar.utf8.count
        }
        byteAt.append(bytes)
        // Runs sorted by their left edge; inside a run CoreText stores glyphs left to right. Glyphs are not sorted
        // by x: advances can be negative, so x can step back inside a run.
        var runs: [(CGFloat, [(CGFloat, CGFloat, Int, CGGlyph, CGFloat, Int)])] = []
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let n = CTRunGetGlyphCount(run)
            let attrs = CTRunGetAttributes(run) as NSDictionary
            let font = attrs[kCTFontAttributeName] as! CTFont
            let h = handle(font)
            var glyphs = [CGGlyph](repeating: 0, count: n)
            var positions = [CGPoint](repeating: .zero, count: n)
            var advances = [CGSize](repeating: .zero, count: n)
            var indices = [CFIndex](repeating: 0, count: n)
            let all = CFRange(location: 0, length: 0)
            CTRunGetGlyphs(run, all, &glyphs)
            CTRunGetPositions(run, all, &positions)
            CTRunGetAdvances(run, all, &advances)
            CTRunGetStringIndices(run, all, &indices)
            var items: [(CGFloat, CGFloat, Int, CGGlyph, CGFloat, Int)] = []
            for i in 0..<n {
                let u = min(max(indices[i], 0), byteAt.count - 1)
                items.append((positions[i].x, positions[i].y, h, glyphs[i], advances[i].width, byteAt[u]))
            }
            if n > 0 { runs.append((positions[0].x, items)) }
        }
        runs.sort { $0.0 < $1.0 }
        var out: [(Int, CGGlyph, CGFloat, CGFloat, CGFloat, Int)] = []
        // The pen starts at the leftmost glyph, not at 0: CoreText hangs trailing whitespace outside the line, so an
        // RTL run's trailing space (visually first) sits at a negative x.
        var pen: CGFloat = runs.first?.0 ?? 0
        for (_, items) in runs {
            for (x, y, h, g, advance, byte) in items {
                out.append((h, g, advance, x - pen, y, byte))
                pen += advance
            }
        }
        return out
    }

    /// The protocol's reply to `shape`: `shaped <n>`, then one line per glyph.
    func reply(_ text: String, size: CGFloat, rtl: Bool) -> String {
        let glyphs = shape(text, size: size, rtl: rtl)
        func num(_ v: CGFloat) -> String { String(format: "%.4f", Double(v)) }
        var reply = "shaped \(glyphs.count)\n"
        for g in glyphs { reply += "\(g.0) \(g.1) \(num(g.2)) \(num(g.3)) \(num(g.4)) \(g.5)\n" }
        return reply
    }
}

/// The child process and the pipe protocol. Calls are read on a background thread; drawing and events are on the
/// main thread. Every exchange is started by the child, so events wait in `queue` until it asks with `next`.
final class Host {
    let child = Process()
    let toChild = Pipe()
    let fromChild = Pipe()
    let shaper = Shaper()
    let lock = NSLock()
    var queue: [String] = []
    var waiting = false
    var quitSent = false
    var pending: [Command] = []
    var onPresent: ([Command]) -> Void = { _ in }
    /// Called on the main thread, after every present before it, when the child asks for an event and none is queued.
    var onIdle: () -> Void = {}

    init(program: String, arguments: [String]) {
        child.executableURL = URL(fileURLWithPath: program)
        child.arguments = arguments
        child.standardInput = toChild
        child.standardOutput = fromChild
    }

    func start() {
        let path = child.executableURL!.path
        guard FileManager.default.isExecutableFile(atPath: path) else { fail("cannot start \(path): not an executable file") }
        do { try child.run() } catch { fail("cannot start \(child.executableURL!.path): \(error)") }
        Thread { self.readLoop() }.start()
    }

    /// Writes to the child; a failed write (the child died) is dropped, and the reader reports the child's status.
    func write(_ text: String) {
        try? toChild.fileHandleForWriting.write(contentsOf: text.data(using: .utf8)!)
    }

    /// Queues `event` for the child's next `next`; a resize replaces a resize still waiting.
    func send(_ event: String) {
        lock.lock(); defer { lock.unlock() }
        if quitSent { return }
        if event == "quit" { quitSent = true }
        if waiting {
            waiting = false
            write(event + "\n")
        } else if event.hasPrefix("resize "), let last = queue.last, last.hasPrefix("resize ") {
            queue[queue.count - 1] = event
        } else {
            queue.append(event)
        }
    }

    func readLoop() {
        let input = fromChild.fileHandleForReading
        var buffer = Data()
        func nextLine() -> String? {
            while true {
                if let nl = buffer.firstIndex(of: 10) {
                    let line = buffer[buffer.startIndex..<nl]
                    buffer.removeSubrange(buffer.startIndex...nl)
                    guard let s = String(data: line, encoding: .utf8) else { fail("child wrote invalid UTF-8") }
                    return s
                }
                let more = input.availableData
                if more.isEmpty { return nil }
                buffer.append(more)
            }
        }
        while let line = nextLine() {
            // Split on space bytes: a space before a combining mark is one Swift Character with it.
            let f = line.utf8.split(separator: 32, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
            switch f.first {
            case "shape":
                guard f.count >= 4, f[2] == "0" || f[2] == "1" else { fail("bad call `\(line)`") }
                let text = f[3...].joined(separator: " ")
                write(shaper.reply(text, size: number(Substring(f[1])), rtl: f[2] == "1"))
            case "fill":
                guard f.count == 6 else { fail("bad call `\(line)`") }
                pending.append(.fill(CGRect(x: number(Substring(f[1])), y: number(Substring(f[2])), width: number(Substring(f[3])), height: number(Substring(f[4]))), color(f[5])))
            case "draw":
                guard f.count == 4 || f.count == 7, let h = Int(f[1]), h >= 0, h < shaper.fonts.count, let n = Int(f[3]), n >= 0
                else { fail("bad call `\(line)`") }
                var glyphs: [CGGlyph] = []
                var points: [CGPoint] = []
                for _ in 0..<n {
                    guard let g = nextLine() else { fail("child closed during draw") }
                    let p = g.split(separator: " ")
                    guard p.count == 3, let id = CGGlyph(p[0]) else { fail("bad glyph `\(g)`") }
                    glyphs.append(id)
                    points.append(CGPoint(x: number(p[1]), y: number(p[2])))
                }
                var turn: CGAffineTransform?
                if f.count == 7 {
                    guard f[4] == "90" || f[4] == "270" else { fail("bad call `\(line)`") }
                    let sign: CGFloat = f[4] == "90" ? 1 : -1
                    turn = CGAffineTransform(a: 0, b: sign, c: -sign, d: 0, tx: number(Substring(f[5])), ty: number(Substring(f[6])))
                }
                pending.append(.glyphs(shaper.fonts[h], glyphs, points, color(f[2]), turn))
            case "present":
                let commands = pending
                pending = []
                DispatchQueue.main.async { self.onPresent(commands) }
            case "next":
                lock.lock()
                let idle = queue.isEmpty
                if idle { waiting = true } else { write(queue.removeFirst() + "\n") }
                lock.unlock()
                if idle { DispatchQueue.main.async { self.onIdle() } }
            default:
                fail("unknown call `\(line)`")
            }
        }
        child.waitUntilExit()
        let status = child.terminationStatus
        if status != 0 { exit(status) }
        lock.lock(); let quit = quitSent; lock.unlock()
        if !quit { fail("the program exited without being sent quit") }
        exit(0)
    }
}

/// The surface: replays the last presented commands. Top-left origin, y down.
final class Surface: NSView {
    var commands: [Command] = []
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func draw(_ dirty: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        for c in commands {
            switch c {
            case let .fill(rect, color):
                ctx.setFillColor(color)
                ctx.fill(rect)
            case let .glyphs(font, glyphs, points, color, turn):
                ctx.saveGState()
                if let turn = turn { ctx.concatenate(turn) }
                ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
                ctx.setFillColor(color)
                // Positions are in text space, which the flipped text matrix maps y to -y.
                let textPoints = points.map { CGPoint(x: $0.x, y: -$0.y) }
                CTFontDrawGlyphs(font, glyphs, textPoints, glyphs.count, ctx)
                ctx.restoreGState()
            }
        }
    }

    override func setFrameSize(_ size: NSSize) {
        super.setFrameSize(size)
        host?.send("resize \(Int(size.width)) \(Int(size.height))")
    }

    /// Keys become `key <name>` (names in `keyNames`); typed characters go through the input manager and become
    /// `text <hex UTF-8>`. IME composition (marked text) is not forwarded yet.
    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags
        let command = flags.contains(.command)
        let shift = flags.contains(.shift) ? "shift-" : ""
        switch event.keyCode {
        case 123: host?.send("key \(shift)\(command ? "cmd-left" : "left")")
        case 124: host?.send("key \(shift)\(command ? "cmd-right" : "right")")
        case 126: host?.send("key \(shift)up")
        case 125: host?.send("key \(shift)down")
        case 115: host?.send("key \(shift)home")
        case 119: host?.send("key \(shift)end")
        case 51: host?.send("key backspace")
        case 117: host?.send("key delete")
        case 36, 76: host?.send("text 0a")
        case _ where command && event.charactersIgnoringModifiers?.lowercased() == "z":
            host?.send(flags.contains(.shift) ? "key shift-cmd-z" : "key cmd-z")
        default:
            if command { super.keyDown(with: event) } else { interpretKeyEvents([event]) }
        }
    }

    override func insertText(_ insertString: Any) {
        let text = (insertString as? NSAttributedString)?.string ?? (insertString as? String) ?? ""
        if !text.isEmpty { host?.send("text \(hex(text))") }
    }

    /// Commands the input manager maps keys to (insertTab:, cancelOperation:…) are not forwarded.
    override func doCommand(by selector: Selector) {}
}

let keyNames: Set<String> = {
    let moves = ["left", "right", "up", "down", "home", "end", "cmd-left", "cmd-right"]
    return Set(moves + moves.map { "shift-" + $0 } + ["backspace", "delete", "cmd-z", "shift-cmd-z"])
}()

func hex(_ text: String) -> String { text.utf8.map { String(format: "%02x", $0) }.joined() }

/// The event line for a `--keys` entry, or nil when it is not a key name or `text:<hex>`.
func keyEvent(_ k: String) -> String? {
    if keyNames.contains(k) { return "key \(k)" }
    guard k.hasPrefix("text:") else { return nil }
    let h = k.dropFirst(5)
    let digits = Array(h.utf8)
    guard !digits.isEmpty, digits.count % 2 == 0, digits.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) || (65...70).contains($0) })
    else { return nil }
    let bytes = stride(from: 0, to: digits.count, by: 2).map { UInt8(String(decoding: digits[$0..<$0 + 2], as: UTF8.self), radix: 16)! }
    guard String(bytes: bytes, encoding: .utf8) != nil else { return nil }
    return "text \(h.lowercased())"
}

/// This host's arguments: those before `--`; the ones after it go to the program.
let split = CommandLine.arguments.firstIndex(of: "--")
let ownArgs = Array(CommandLine.arguments[..<(split ?? CommandLine.arguments.count)])
let programArgs = split.map { Array(CommandLine.arguments[($0 + 1)...]) } ?? []

func arg(_ name: String) -> String? {
    let a = ownArgs
    guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
    return a[i + 1]
}

// `--shape <size> <0|1> <text>`: print the reply to that `shape` call and exit (scripts/host-check.sh).
if let i = ownArgs.firstIndex(of: "--shape"), i + 3 < ownArgs.count {
    print(Shaper().reply(ownArgs[i + 3], size: number(Substring(ownArgs[i + 1])), rtl: ownArgs[i + 2] == "1"), terminator: "")
    exit(0)
}

guard let program = arg("--program") else {
    FileHandle.standardError.write("usage: lawh-bidi-caret --program <path> [--size WxH] [--title <text>] [--snapshot <png> --keys k1,k2,...] [-- args] | --shape <size> <0|1> <text>\n".data(using: .utf8)!)
    exit(2)
}

// A write to a dead child must fail the write, not kill the host; the reader then reports the child's status.
signal(SIGPIPE, SIG_IGN)
var host: Host? = Host(program: program, arguments: programArgs)
let app = NSApplication.shared
/// `--size WxH` (points), 900x240 when absent.
func startSize() -> NSSize {
    guard let v = arg("--size") else { return NSSize(width: 900, height: 240) }
    let parts = v.split(separator: "x").compactMap { Int($0) }
    guard parts.count == 2, parts[0] > 0, parts[1] > 0 else { fail("--size takes WxH, got `\(v)`") }
    return NSSize(width: parts[0], height: parts[1])
}
let surface = Surface(frame: NSRect(origin: .zero, size: startSize()))

if let png = arg("--snapshot") {
    let keys = (arg("--keys") ?? "").split(separator: ",").map(String.init)
    let events = keys.map { k -> String in
        guard let e = keyEvent(k) else {
            let names = keyNames.sorted().joined(separator: " ")
            FileHandle.standardError.write("lawh-host: unknown key `\(k)`; expected one of \(names), or text:<hex of valid UTF-8>\n".data(using: .utf8)!)
            exit(2)
        }
        return e
    }
    surface.appearance = NSAppearance(named: .aqua)
    var frames = 0
    var taken = false
    host!.onPresent = { commands in
        surface.commands = commands
        frames += 1
    }
    // Every key has been handled once the program asks for an event and none is left: the last frame is the snapshot.
    host!.onIdle = {
        guard !taken else { return }
        taken = true
        guard frames > 0 else { fail("the program asked for events without presenting a frame") }
        let rep = surface.bitmapImageRepForCachingDisplay(in: surface.bounds)!
        surface.cacheDisplay(in: surface.bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { fail("cannot encode the PNG") }
        do { try data.write(to: URL(fileURLWithPath: png)) } catch { fail("cannot write \(png): \(error)") }
        print("\(frames) frames -> \(png)")
        host!.send("quit")
    }
    host!.send("resize \(Int(surface.frame.width)) \(Int(surface.frame.height))")
    for e in events { host!.send(e) }
    host!.start()
    app.run()
}

app.setActivationPolicy(.regular)
host!.onPresent = { commands in
    surface.commands = commands
    surface.needsDisplay = true
}
let window = NSWindow(contentRect: surface.frame, styleMask: [.titled, .closable, .miniaturizable, .resizable],
                      backing: .buffered, defer: false)
window.title = arg("--title") ?? "Lawh — BiDi caret demo"
window.contentView = surface
window.center()

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    func windowWillClose(_ notification: Notification) { host?.send("quit") }
}
let delegate = Delegate()
app.delegate = delegate
window.delegate = delegate
host!.send("resize \(Int(surface.frame.width)) \(Int(surface.frame.height))")
host!.start()
window.makeKeyAndOrderFront(nil)
window.makeFirstResponder(surface)
app.activate(ignoringOtherApps: true)
app.run()
