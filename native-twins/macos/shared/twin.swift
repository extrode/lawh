// The part both macOS twins share: the command line, the gallery's catalogs, the window, and the scripted run that
// Lawh's perf and snapshot scripts drive (scripts/parity-check-macos.sh). Each twin supplies only its content view.
//
//   --size WxH              the content size in points (default 900x640, the gallery's)
//   --locale en|ar          the language; ar also lays out right to left (default en)
//   --locales <dir>         the gallery's catalogs, <dir>/en.ftl and <dir>/ar.ftl (default src/demos/gallery/locales)
//   --appearance <mode>     light|dark|hc-light|hc-dark (default: follow system)
//   --inactive              render as an inactive (non-key) window
//   --snapshot <png>        after the script (or the first frame), the content view drawn to <png>, then quit
//   --ui-script a,b,…       steps, a subset of Lawh's --ui-script: tab, shift-tab, left, right, up, down, text:<hex>,
//                           click:XxY, scroll:DXxDY@XxY, resize:WxH, wait:<ms>, close. Quits after the last step.
//   --quit-after-frames N   quit once N frames were drawn (the first frame is 1)
//   --log-events            print `live <w>x<h> <µs>` per size a live resize drew (the drag event to the frame drawn,
//                           as Lawh's gallery prints), and `frame <n>` per frame
// Set LAWH_OFFSCREEN=1 to run headless (.prohibited activation policy, no window ordering/activation).
// Bad arguments exit 2 with a message on stderr.
import AppKit

func die(_ s: String) -> Never {
    FileHandle.standardError.write("twin: \(s)\n".data(using: .utf8)!)
    exit(2)
}

func twinAppearance(_ name: String) -> NSAppearance? {
    switch name {
    case "light": return NSAppearance(named: .aqua)
    case "dark": return NSAppearance(named: .darkAqua)
    case "hc-light": return NSAppearance(named: .accessibilityHighContrastAqua)
    case "hc-dark": return NSAppearance(named: .accessibilityHighContrastDarkAqua)
    default: return nil
    }
}

struct TwinOptions {
    var width = 900.0, height = 640.0
    var locale = "en"
    var locales = "src/demos/gallery/locales"
    var appearance = ""
    var inactive = false
    var offscreen = ProcessInfo.processInfo.environment["LAWH_OFFSCREEN"] == "1"
    var snapshot = ""
    var script: [String] = []
    var scripted = false
    var quitAfterFrames = 0
    var logEvents = false

    static func parse(_ args: [String]) -> TwinOptions {
        var o = TwinOptions()
        var i = 1
        func value() -> String {
            i += 1
            guard i < args.count else { die("\(args[i - 1]) needs a value") }
            return args[i]
        }
        while i < args.count {
            switch args[i] {
            case "--size":
                let v = value(), p = v.split(separator: "x")
                guard p.count == 2, let w = Double(p[0]), let h = Double(p[1]) else { die("--size takes WxH, got `\(v)`") }
                o.width = w; o.height = h
            case "--locale":
                o.locale = value()
                guard o.locale == "en" || o.locale == "ar" else { die("--locale takes en or ar") }
            case "--locales": o.locales = value()
            case "--appearance":
                o.appearance = value()
                guard twinAppearance(o.appearance) != nil else { die("--appearance takes light|dark|hc-light|hc-dark") }
            case "--inactive": o.inactive = true
            case "--snapshot": o.snapshot = value()
            case "--ui-script":
                o.script = value().split(separator: ",").map(String.init); o.scripted = true
            case "--quit-after-frames":
                guard let n = Int(value()), n > 0 else { die("--quit-after-frames takes a count over 0") }
                o.quitAfterFrames = n
            case "--log-events": o.logEvents = true
            default: die("unknown argument `\(args[i])`")
            }
            i += 1
        }
        // A bare executable has no .lproj for AppKit to take its direction from; force it, before NSApp exists.
        if o.locale == "ar" { UserDefaults.standard.set(true, forKey: "NSForceRightToLeftWritingDirection") }
        return o
    }
}

/// The gallery's Fluent catalogs, read as plain `key = value` lines: enough for its messages, whose only placeables
/// are `{ $event }` and `{ NUMBER($number) }`. A key missing in the locale falls back to English.
struct Catalog {
    var en: [String: String] = [:], local: [String: String] = [:]
    let rtl: Bool

    init(_ o: TwinOptions) {
        rtl = o.locale == "ar"
        en = Catalog.read("\(o.locales)/en.ftl")
        local = o.locale == "en" ? en : Catalog.read("\(o.locales)/\(o.locale).ftl")
    }

    static func read(_ path: String) -> [String: String] {
        guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { die("cannot read \(path)") }
        var m: [String: String] = [:]
        for line in text.split(separator: "\n") where !line.hasPrefix("#") {
            guard let eq = line.range(of: " = ") else { continue }
            m[String(line[..<eq.lowerBound])] = String(line[eq.upperBound...])
        }
        return m
    }

    func t(_ key: String, _ args: [String: String] = [:]) -> String {
        var s = local[key] ?? en[key] ?? key
        for (k, v) in args {
            // Fluent isolates each placeable (FSI … PDI), as Lawh's catalogs do: the same strings reach the screen and AX.
            let w = "\u{2068}\(v)\u{2069}"
            s = s.replacingOccurrences(of: "{ NUMBER($\(k)) }", with: w).replacingOccurrences(of: "{ $\(k) }", with: w)
        }
        return s
    }
}

/// The kit's edit and dialog words, which Lawh takes from its own catalog (src/kit/locale).
let kitWords: [String: [String: String]] = [
    "en": ["undo": "Undo", "cancel": "Cancel"],
    "ar": ["undo": "تراجع", "cancel": "إلغاء"],
]

final class TwinWindow: NSWindow {
    var forcedKey: Bool?
    override var isKeyWindow: Bool { forcedKey ?? super.isKeyWindow }
    override var isMainWindow: Bool { forcedKey ?? super.isMainWindow }
}

/// The window and the scripted run. `make` builds the content view for the catalog; `status` sets the status text.
final class TwinHost: NSObject, NSWindowDelegate {
    let o: TwinOptions
    let window: TwinWindow
    var frames = 0
    var steps: ArraySlice<String>

    init(_ o: TwinOptions, title: String, content: NSView) {
        self.o = o
        steps = o.script[...]
        window = TwinWindow(contentRect: NSRect(x: 0, y: 0, width: o.width, height: o.height),
                            styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: o.offscreen)
        super.init()
        window.title = title
        window.contentView = content
        window.delegate = self
        window.isReleasedWhenClosed = false
        if let appearance = twinAppearance(o.appearance) { window.appearance = appearance }
        if o.inactive {
            window.forcedKey = false
        } else if o.offscreen {
            window.forcedKey = true
        }
        if !o.offscreen { window.center() }
    }

    func run() {
        setvbuf(stdout, nil, _IOLBF, 0)
        let app = NSApplication.shared
        if let appearance = twinAppearance(o.appearance) { app.appearance = appearance }
        if o.offscreen {
            app.setActivationPolicy(.prohibited)
        } else {
            app.setActivationPolicy(.regular)
            if o.inactive {
                window.orderFront(nil)
            } else {
                window.makeKeyAndOrderFront(nil)
                app.activate(ignoringOtherApps: true)
            }
        }
        if o.inactive {
            NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: window)
        }
        DispatchQueue.main.async { self.drew(); self.next() }
        app.run()
    }

    func windowWillClose(_ notification: Notification) { exit(0) }

    func windowDidResize(_ notification: Notification) {
        guard o.logEvents, window.inLiveResize else { return }
        window.displayIfNeeded()
        CATransaction.flush()
        let start = NSApp.currentEvent?.timestamp ?? ProcessInfo.processInfo.systemUptime
        let us = Int((ProcessInfo.processInfo.systemUptime - start) * 1e6)
        let s = window.contentView!.frame.size
        print("live \(Int(s.width))x\(Int(s.height)) \(us)")
    }

    /// A frame was drawn: count it, and quit when that was the last one asked for.
    func drew() {
        window.displayIfNeeded()
        CATransaction.flush()
        frames += 1
        if o.logEvents { print("frame \(frames)") }
        if o.quitAfterFrames > 0 && frames >= o.quitAfterFrames { finish() }
    }

    func finish() {
        if !o.snapshot.isEmpty { snapshot(to: o.snapshot) }
        exit(0)
    }

    func snapshot(to path: String) {
        let v = window.contentView!
        v.layoutSubtreeIfNeeded()
        let appearance = window.appearance ?? window.effectiveAppearance
        appearance.performAsCurrentDrawingAppearance {
            guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { die("cannot snapshot") }
            v.cacheDisplay(in: v.bounds, to: rep)
            guard let png = rep.representation(using: .png, properties: [:]) else { die("cannot encode \(path)") }
            do { try png.write(to: URL(fileURLWithPath: path)) } catch { die("cannot write \(path)") }
        }
    }

    /// Runs the next step, lets the run loop draw, and goes on; quits after the last (scripted or snapshot runs).
    func next() {
        guard let step = steps.popFirst() else {
            if o.scripted || !o.snapshot.isEmpty { finish() }
            return
        }
        if step.hasPrefix("wait:") {
            guard let ms = Double(step.dropFirst(5)) else { die("bad step `\(step)`") }
            DispatchQueue.main.asyncAfter(deadline: .now() + ms / 1000) { self.drew(); self.next() }
            return
        }
        if step == "close" { finish() }
        perform(step)
        DispatchQueue.main.async { self.drew(); self.next() }
    }

    func perform(_ step: String) {
        let arrows: [String: (UInt16, Int)] = ["left": (123, NSLeftArrowFunctionKey), "right": (124, NSRightArrowFunctionKey),
                                               "down": (125, NSDownArrowFunctionKey), "up": (126, NSUpArrowFunctionKey)]
        if step == "tab" || step == "shift-tab" {
            key(48, "\t", step == "tab" ? [] : [.shift])
        } else if let (code, ch) = arrows[step] {
            key(code, String(Character(UnicodeScalar(UInt32(ch))!)), [.function, .numericPad])
        } else if step.hasPrefix("text:") {
            let hex = Array(step.dropFirst(5))
            var bytes: [UInt8] = []
            var i = 0
            while i + 1 < hex.count { bytes.append(UInt8(String(hex[i...i + 1]), radix: 16) ?? 0); i += 2 }
            key(0, String(decoding: bytes, as: UTF8.self), [])
        } else if step.hasPrefix("resize:") {
            let p = step.dropFirst(7).split(separator: "x")
            guard p.count == 2, let w = Double(p[0]), let h = Double(p[1]) else { die("bad step `\(step)`") }
            window.setContentSize(NSSize(width: w, height: h))
        } else if step.hasPrefix("click:") {
            let at = point(step.dropFirst(6))
            func mouse(_ t: NSEvent.EventType) -> NSEvent {
                NSEvent.mouseEvent(with: t, location: at, modifierFlags: [], timestamp: now(), windowNumber: window.windowNumber,
                                   context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            }
            // The up goes in the queue first: a control's mouse-down tracks the mouse until it takes an up from there.
            NSApp.postEvent(mouse(.leftMouseUp), atStart: false)
            window.sendEvent(mouse(.leftMouseDown))
        } else if step.hasPrefix("scroll:") {
            let s = step.dropFirst(7).split(separator: "@")
            guard s.count == 2 else { die("bad step `\(step)`") }
            let d = s[0].split(separator: "x").compactMap { Int32($0) }
            guard d.count == 2 else { die("bad step `\(step)`") }
            let at = window.convertPoint(toScreen: point(s[1]))
            let cg = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: d[1], wheel2: d[0], wheel3: 0)!
            cg.location = CGPoint(x: at.x, y: NSScreen.screens[0].frame.height - at.y)
            // --log-events: `scroll <µs>` from the event to its frame on screen, as Lawh logs it (spec 016 scroll metric).
            let t0 = now()
            window.sendEvent(NSEvent(cgEvent: cg)!)
            if o.logEvents {
                window.displayIfNeeded()
                CATransaction.flush()
                print("scroll \(Int((now() - t0) * 1e6))")
            }
        } else {
            die("unknown step `\(step)`")
        }
    }

    func now() -> TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// `XxY` from the content's top left, in window coordinates.
    func point(_ s: Substring) -> NSPoint {
        let p = s.split(separator: "x").compactMap { Double($0) }
        guard p.count == 2 else { die("bad point `\(s)`") }
        return NSPoint(x: p[0], y: window.contentView!.frame.height - p[1])
    }

    func key(_ code: UInt16, _ chars: String, _ mods: NSEvent.ModifierFlags) {
        for t in [NSEvent.EventType.keyDown, .keyUp] {
            window.sendEvent(NSEvent.keyEvent(with: t, location: .zero, modifierFlags: mods, timestamp: now(),
                                              windowNumber: window.windowNumber, context: nil, characters: chars,
                                              charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code)!)
        }
    }
}

/// 16 by 16 RGBA: a checkerboard of 4 by 4 cells, accent blue and white (the gallery's `Gallery.pixels`).
func checkerboard() -> NSImage {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 16, pixelsHigh: 16, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 64, bitsPerPixel: 32)!
    let px = rep.bitmapData!
    for y in 0..<16 { for x in 0..<16 {
        let blue = (x / 4 + y / 4) % 2 == 0, i = (y * 16 + x) * 4
        px[i] = blue ? 0x25 : 0xFF; px[i + 1] = blue ? 0x63 : 0xFF; px[i + 2] = blue ? 0xEB : 0xFF; px[i + 3] = 255
    } }
    let img = NSImage(size: NSSize(width: 16, height: 16))
    img.addRepresentation(rep)
    return img
}

let canvasFill = NSColor(srgbRed: 245 / 255, green: 158 / 255, blue: 11 / 255, alpha: 1)
let canvasBorder = NSColor(srgbRed: 146 / 255, green: 64 / 255, blue: 14 / 255, alpha: 1)
