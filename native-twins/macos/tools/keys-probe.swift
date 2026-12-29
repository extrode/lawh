// AppKit's own keys for the controls whose keys spec 020 could only choose (R23 popup, R26 radio buttons, R57 search
// field, R60 combo box), read from real controls in a key window. Each row puts one control in a known state, gives it
// the focus, posts key events (CGEvent, to this process only) and prints what changed. Menus and lists are really open.
//
//   keys-probe [--only popup|column|row|swiftui|combo|search]
//
// Popups and radio buttons take the focus only with System Settings > Keyboard > Keyboard navigation on; the first line
// says whether it is. AppKit reads it from the user's settings alone, and this tool does not write them.
// A row reads `<control> | <state> | <keys> | <what followed>`; `went on` names what the control let through to the
// window: `default` its default button, `cancel` cancelOperation, `key` the window's keyDown, `unused` nothing took it.
// It needs the screen and the front for about two minutes: run it through scripts/with-screen.sh. A row the window was
// not key for says `NOT KEY` and the exit code is 1. Build: native-twins/macos/build.sh.
import AppKit
import SwiftUI

setvbuf(stdout, nil, _IOLBF, 0)
var only = ""
var arguments = CommandLine.arguments.dropFirst()
while let a = arguments.popFirst() {
    switch a {
    case "--only": only = arguments.popFirst() ?? ""
    default: FileHandle.standardError.write("keys-probe: unknown argument `\(a)`\n".data(using: .utf8)!); exit(2)
    }
}
/// What the controls let through, and how often a control sent its action.
var wentOn: [String] = []
var actions = 0

final class ProbeWindow: NSWindow {
    // NSWindow's own keyDown moves the focus at Tab, presses at Space and finds the default button at Return.
    override func keyDown(with event: NSEvent) { wentOn.append("key"); super.keyDown(with: event) }
    // Where a key nobody used ends: AppKit beeps.
    override func noResponder(for eventSelector: Selector) { if eventSelector != #selector(NSResponder.keyUp(with:)) { wentOn.append("unused") } }
    override func cancelOperation(_ sender: Any?) { wentOn.append("cancel") }
}

final class Probe: NSObject, NSComboBoxDelegate {
    @objc func acted(_ sender: Any?) { actions += 1 }
    @objc func accept(_ sender: Any?) { wentOn.append("default") }
    @objc func cancel(_ sender: Any?) { wentOn.append("cancel button") }
    var listOpen = false
    var menuOpen = false
    var openMenu: NSMenu?
    func comboBoxWillPopUp(_ notification: Notification) { listOpen = true }
    func comboBoxWillDismiss(_ notification: Notification) { listOpen = false }
    @objc func menuBegan(_ n: Notification) { menuOpen = true; openMenu = n.object as? NSMenu }
    @objc func menuEnded(_ n: Notification) { menuOpen = false }
}
let probe = Probe()
NotificationCenter.default.addObserver(probe, selector: #selector(Probe.menuBegan(_:)), name: NSMenu.didBeginTrackingNotification, object: nil)
NotificationCenter.default.addObserver(probe, selector: #selector(Probe.menuEnded(_:)), name: NSMenu.didEndTrackingNotification, object: nil)

let window = ProbeWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 420), styleMask: [.titled, .closable],
                         backing: .buffered, defer: false)
window.title = "Lawh keys probe: please leave the keys and pointer alone for 2 minutes"
window.isReleasedWhenClosed = false

let first = NSTextField(string: "first")
let popup = NSPopUpButton(frame: .zero, pullsDown: false)
popup.addItems(withTitles: ["Light", "Dark", "Auto", "Delta"])
popup.target = probe
popup.action = #selector(Probe.acted(_:))
/// Radio buttons of one group: one superview, one action.
func radios(_ orientation: NSUserInterfaceLayoutOrientation) -> [NSButton] {
    let all = ["A", "B", "C", "D"].map { NSButton(radioButtonWithTitle: $0, target: probe, action: #selector(Probe.acted(_:))) }
    let stack = NSStackView(views: all)
    stack.orientation = orientation
    body.addArrangedSubview(stack)
    return all
}
let body = NSStackView(views: [first, popup])
body.orientation = .vertical
body.alignment = .leading
body.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
let column = radios(.vertical)
let row = radios(.horizontal)
/// SwiftUI's radio buttons, the same four.
final class Picked: ObservableObject { @Published var at = -1 }
struct RadioPicker: View {
    @ObservedObject var picked: Picked
    var body: some View {
        Picker("", selection: $picked.at) { ForEach(0..<4) { Text(["A", "B", "C", "D"][$0]).tag($0) } }.pickerStyle(.radioGroup)
    }
}
let picked = Picked()
let swiftui = NSHostingView(rootView: RadioPicker(picked: picked))
body.addArrangedSubview(swiftui)
/// The radio buttons SwiftUI made, from the top.
func inside(_ v: NSView) -> [NSView] {
    v.subviews.flatMap { $0.acceptsFirstResponder && !($0 is NSHostingView<RadioPicker>) ? [$0] : inside($0) }
}
let combo = NSComboBox()
combo.addItems(withObjectValues: ["Courier", "Menlo", "Monaco", "Osaka"])
combo.delegate = probe
combo.target = probe
combo.action = #selector(Probe.acted(_:))
combo.widthAnchor.constraint(equalToConstant: 200).isActive = true
body.addArrangedSubview(combo)
let search = NSSearchField()
search.target = probe
search.action = #selector(Probe.acted(_:))
search.widthAnchor.constraint(equalToConstant: 200).isActive = true
body.addArrangedSubview(search)
let last = NSTextField(string: "last")
body.addArrangedSubview(last)
let accept = NSButton(title: "OK", target: probe, action: #selector(Probe.accept(_:)))
accept.keyEquivalent = "\r"
let cancel = NSButton(title: "Cancel", target: probe, action: #selector(Probe.cancel(_:)))
body.addArrangedSubview(NSStackView(views: [cancel, accept]))
window.contentView = body
window.center()

/// Runs `body` on the main thread, a tracking menu's loop included.
func main<T>(_ body: @escaping () -> T) -> T {
    var out: T?
    let done = DispatchSemaphore(value: 0)
    CFRunLoopPerformBlock(CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue) { out = body(); done.signal() }
    CFRunLoopWakeUp(CFRunLoopGetMain())
    done.wait()
    return out!
}

func pause(_ ms: UInt32) { usleep(ms * 1000) }

let codes: [String: CGKeyCode] = ["space": 49, "return": 36, "up": 126, "down": 125, "left": 123, "right": 124, "f4": 118,
                                  "home": 115, "end": 119, "esc": 53, "tab": 48, "a": 0, "d": 2, "l": 37, "m": 46, "o": 31, "x": 7]
/// Posts one key, as `alt-down`, to this process; `wait` posts none and gives a list time to close.
func key(_ name: String) {
    if name == "wait" { pause(1500); return }
    let parts = name.split(separator: "-").map(String.init)
    for down in [true, false] {
        let e = CGEvent(keyboardEventSource: nil, virtualKey: codes[parts.last!]!, keyDown: down)!
        var flags: CGEventFlags = []
        if parts.contains("alt") { flags.insert(.maskAlternate) }
        if ["up", "down", "left", "right"].contains(parts.last!) { flags.formUnion([.maskNumericPad, .maskSecondaryFn]) }
        if ["home", "end", "f4"].contains(parts.last!) { flags.insert(.maskSecondaryFn) }
        e.flags = flags
        e.postToPid(getpid())
        pause(30)
    }
    pause(350)
}

/// The row an open combo box list highlights, or none.
func listRow() -> String {
    func table(_ v: NSView) -> NSTableView? { (v as? NSTableView) ?? v.subviews.lazy.compactMap(table).first }
    for w in NSApp.windows where w !== window && w.isVisible {
        if let c = w.contentView, let t = table(c) { return t.selectedRow < 0 ? "none" : String(t.selectedRow) }
    }
    return "no table"
}

func focusName() -> String {
    guard let r = window.firstResponder else { return "none" }
    if r === window { return "window" }
    let view = ((r as? NSText)?.delegate as? NSView) ?? (r as? NSView)
    if let i = column.firstIndex(where: { $0 === view }) { return "column \(i)" }
    if let i = row.firstIndex(where: { $0 === view }) { return "row \(i)" }
    if let view, view.isDescendant(of: swiftui) {
        return "swiftui \(inside(swiftui).firstIndex(where: { $0 === view }).map(String.init) ?? "?") \(type(of: view))"
    }
    for (n, v) in [("first", first), ("popup", popup), ("combo", combo), ("search", search), ("last", last), ("OK", accept), ("Cancel", cancel)] as [(String, NSView)]
        where v === view { return n }
    return "\(type(of: r))"
}

func on(_ g: [NSButton]) -> String { g.indices.filter { g[$0].state == .on }.map(String.init).joined(separator: ",") }

/// All that a key can change, in words.
func state(_ control: String) -> String {
    var s: [String] = []
    switch control {
    case "popup":
        s.append("picked \(popup.indexOfSelectedItem)")
        s.append(probe.menuOpen ? "OPEN at \(probe.openMenu?.highlightedItem?.title ?? "none")" : "shut")
    case "column": s.append("on [\(on(column))]")
    case "row": s.append("on [\(on(row))]")
    case "swiftui": s.append("on [\(picked.at)]")
    case "combo":
        s.append("text `\(combo.stringValue)` (\(combo.currentEditor()?.string ?? "-"))")
        s.append("index \(combo.indexOfSelectedItem)")
        let row = listRow()
        s.append(probe.listOpen || row != "no table" ? "OPEN at \(row)" : "shut")
    default: s.append("text `\(search.stringValue)`")
    }
    s.append("focus \(focusName())")
    if actions > 0 { s.append("acted \(actions)") }
    if !wentOn.isEmpty { s.append("went on: \(wentOn.joined(separator: ", "))") }
    return s.joined(separator: "; ")
}

var lost = 0
/// One row: `setup` on the main thread, then each key, with the state after each.
func check(_ control: String, _ what: String, _ keys: [String], _ setup: @escaping () -> Void) {
    if !only.isEmpty && only != control { return }
    for _ in 0..<3 where main({ probe.menuOpen || probe.listOpen }) { key("esc") }
    main {
        combo.stringValue = ""
        combo.deselectItem(at: max(combo.indexOfSelectedItem, 0))
        search.stringValue = ""
        for b in column + row { b.state = .off; b.isEnabled = true }
        popup.selectItem(at: 1)
        picked.at = -1
        setup()
    }
    pause(150)
    main { actions = 0; wentOn = [] }
    var line = "\(control) | \(what) | start: \(main { state(control) })"
    for k in keys {
        guard main({ window.isKeyWindow && NSApp.isActive }) else { lost += 1; line += " | NOT KEY"; break }
        key(k)
        line += " | \(k): \(main { state(control) })"
        main { actions = 0; wentOn = [] }
    }
    print(line)
}

func focus(_ v: NSView) { if !window.makeFirstResponder(v) { print("refused the focus: \(v)") } }

func run() {
    let popupFocus = { focus(popup) }
    check("popup", "open, picks", ["space", "down", "return"], popupFocus)
    check("popup", "open, space picks", ["space", "up", "space"], popupFocus)
    check("popup", "open, ends", ["space", "end", "down", "home", "up"], popupFocus)
    check("popup", "open, letter", ["space", "a", "return"], popupFocus)
    check("popup", "open, tab", ["space", "down", "tab"], popupFocus)
    for k in ["space", "return", "up", "down", "alt-down", "alt-up", "f4", "home", "end", "esc", "tab", "a", "l"] {
        check("popup", "shut", [k], popupFocus)
    }
    check("popup", "shut, after a letter", ["a", "space", "esc"], popupFocus)

    for (name, g) in [("column", column), ("row", row)] {
        for k in ["up", "down", "left", "right", "home", "end", "return", "space"] {
            check(name, "second on", [k], { g[1].state = .on; focus(g[1]) })
        }
        check(name, "first on, ends", ["up", "left"], { g[0].state = .on; focus(g[0]) })
        check(name, "last on, ends", ["down", "right"], { g[3].state = .on; focus(g[3]) })
        check(name, "none on", ["space"], { focus(g[0]) })
        check(name, "none on, arrow", ["down"], { focus(g[0]) })
        check(name, "third disabled", ["down"], { g[1].state = .on; g[2].isEnabled = false; focus(g[1]) })
        check(name, "Tab from the picked one", ["tab"], { g[1].state = .on; focus(g[1]) })
    }
    // SwiftUI gives the focus to a proxy view, so the picker is reached as the user reaches it: by Tab.
    for k in ["up", "down", "left", "right", "space", "tab"] {
        check("swiftui", "second on", ["tab", k, k], { picked.at = 1; focus(row[3]) })
    }
    check("swiftui", "none on", ["tab", "space", "down"], { picked.at = -1; focus(row[3]) })
    check("swiftui", "ends", ["tab", "down", "up"], { picked.at = 3; focus(row[3]) })
    check("column", "Tab into the group", ["tab", "tab", "tab"], { column[2].state = .on; focus(popup) })

    let menlo = { combo.stringValue = "Menlo"; focus(combo) }
    for k in ["down", "alt-down", "up", "alt-up", "f4", "esc", "return", "tab"] { check("combo", "shut, Menlo", [k], menlo) }
    check("combo", "open, highlight", ["down", "down", "up", "up", "up"], menlo)
    check("combo", "open, last end", ["down", "down", "down", "down", "down"], menlo)
    check("combo", "open, Return", ["down", "down", "return", "return"], menlo)
    check("combo", "open, Esc", ["down", "down", "esc", "esc"], menlo)
    check("combo", "open, Tab after an arrow", ["down", "down", "tab"], menlo)
    check("combo", "open, Tab at once", ["down", "tab"], menlo)
    check("combo", "open, typing", ["down", "o", "return"], menlo)
    check("combo", "typing opens", ["m"], { combo.stringValue = ""; focus(combo) })
    check("combo", "empty, open", ["down", "down", "return"], { combo.stringValue = ""; focus(combo) })
    check("combo", "open, typed item, Tab", ["m", "down", "tab"], { combo.stringValue = ""; focus(combo) })

    check("search", "text", ["esc", "esc"], { search.stringValue = "abc"; focus(search) })
    check("search", "typed", ["x", "esc", "esc"], { focus(search) })
    check("search", "empty", ["esc"], { focus(search) })
    check("search", "text, down", ["down"], { search.stringValue = "abc"; focus(search) })
    main { cancel.keyEquivalent = "\u{1b}" }
    check("search", "text, beside a Cancel button", ["esc", "esc"], { search.stringValue = "abc"; focus(search) })
    check("search", "empty, beside a Cancel button", ["esc"], { focus(search) })
    check("combo", "open, beside a Cancel button", ["down", "esc", "esc"], menlo)
    main { cancel.keyEquivalent = "" }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
Thread.detachNewThread {
    pause(800)
    print("keys-probe: macOS \(ProcessInfo.processInfo.operatingSystemVersionString), keyboard navigation \(main { NSApp.isFullKeyboardAccessEnabled } ? "on" : "off"), popup takes Tab \(main { popup.canBecomeKeyView }), key \(main { window.isKeyWindow && NSApp.isActive })")
    run()
    print("keys-probe: \(lost) rows not key")
    exit(lost == 0 ? 0 : 1)
}
app.run()
