// what: Japanese IME check, in two halves.
//       select (run inside imeprobe.app, a minimal LSUIElement bundle started with `open`, so it isn't a child of the
//       terminal: selecting a source from a terminal child brought the terminal to the front): enable the Kotoeri
//       Romaji input method, then its Japanese mode, select it and wait until it is current; or select U.S. back and
//       disable what was enabled. Writes the current source id to <out-file>.
//       type (run from the terminal, which has the Accessibility grant): post the romaji keys through the HID tap
//       while the editor owns the front window, read the focused element's AX value (and AXMarkedTextRange where
//       exposed) after the keys and after Return.
// use:  open -g -W -n imeprobe.app --args select jp|us <out-file>     (imeprobe-app.sh builds the bundle)
//       imeprobe type <pid> nihon     prints: marked=<range or -> before=<value> after_keys=<value> after_return=<value>
import AppKit
import Carbon
let a = CommandLine.arguments
let jp = "com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese", parentID = "com.apple.inputmethod.Kotoeri.RomajiTyping", us = "com.apple.keylayout.US"
func find(_ id: String) -> TISInputSource? {
    (TISCreateInputSourceList([kTISPropertyInputSourceID as String: id] as CFDictionary, true)?.takeRetainedValue() as? [TISInputSource])?.first }
func curID() -> String { let c = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
    guard let p = TISGetInputSourceProperty(c, kTISPropertyInputSourceID) else { return "?" }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String }
if a[1] == "select" {
    NSApplication.shared.setActivationPolicy(.accessory)
    let out = a[3]; let mark = "/tmp/imeprobe-enabled-parent"
    if a[2] == "jp" {
        guard let s = find(jp) else { try? "no \(jp)\n".write(toFile: out, atomically: true, encoding: .utf8); exit(3) }
        if let p = find(parentID) { if TISGetInputSourceProperty(p, kTISPropertyInputSourceIsEnabled).map({ CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque($0).takeUnretainedValue()) }) != true {
            FileManager.default.createFile(atPath: mark, contents: nil) }; TISEnableInputSource(p) }
        TISEnableInputSource(s); usleep(300_000); TISSelectInputSource(s)
        for _ in 0..<30 where curID() != jp { usleep(100_000); TISSelectInputSource(s) }
    } else {
        if let u = find(us) { TISSelectInputSource(u) }; usleep(300_000)
        if let s = find(jp) { TISDisableInputSource(s) }
        if FileManager.default.fileExists(atPath: mark), let p = find(parentID) { TISDisableInputSource(p); try? FileManager.default.removeItem(atPath: mark) }
        for _ in 0..<20 where curID() != us { usleep(100_000); if let u = find(us) { TISSelectInputSource(u) } }
    }
    try? (curID() + "\n").write(toFile: out, atomically: true, encoding: .utf8); exit(0)
}
let pid = pid_t(a[2])!; let romaji = a.count > 3 ? a[3] : "nihon"
func attr(_ e: AXUIElement, _ n: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil }
let app = AXUIElementCreateApplication(pid)
func focusValue() -> String {
    guard let f = attr(app, kAXFocusedUIElementAttribute) else { return "<no focus>" }
    let e = f as! AXUIElement; guard let v = attr(e, kAXValueAttribute) as? String else { return "<no value>" }
    return String(v.prefix(16)).replacingOccurrences(of: "\n", with: "⏎") }
func marked() -> String {
    guard let f = attr(app, kAXFocusedUIElementAttribute), let r = attr(f as! AXUIElement, "AXMarkedTextRange") else { return "-" }
    var cr = CFRange(); AXValueGetValue(r as! AXValue, .cfRange, &cr); return "\(cr.location),\(cr.length)" }
let codes: [Character: CGKeyCode] = ["a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "k": 40, "n": 45, "m": 46, "o": 31,
    "u": 32, "i": 34, "p": 35, "e": 14, "r": 15, "y": 16, "t": 17, "w": 13, "j": 38, "b": 11]
let src = CGEventSource(stateID: .hidSystemState)
func frontPid() -> Int { let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    // skip the input method's own windows (Kotoeri's marked-text and candidate windows sit in front while composing)
    for w in l where (w[kCGWindowLayer as String] as? Int) == 0 { if let p = w[kCGWindowOwnerPID as String] as? Int {
        let path = NSRunningApplication(processIdentifier: pid_t(p))?.bundleURL?.path ?? ""
        if path.contains("Input Methods") || path.contains("TextInput") || path.contains("Kotoeri") || path.contains("JapaneseIM") { continue }
        return p } }; return -1 }
// keys go to the editor's pid only (CGEventPostToPid), so they can't land in another window: selecting a source from
// a terminal-launched tool brings the terminal forward, which stopped the HID-tap version
var frontAtKeys = -1
func key(_ c: CGKeyCode) { if frontAtKeys < 0 { frontAtKeys = frontPid() }
    if frontPid() != Int(pid) { let fp = frontPid(); print("imeprobe: pid \(pid) lost the front to \(fp) (\(NSRunningApplication(processIdentifier: pid_t(fp))?.bundleURL?.path ?? "?")); stopped source=\(curID())"); exit(5) }
    let d = CGEvent(keyboardEventSource: src, virtualKey: c, keyDown: true)!, u = CGEvent(keyboardEventSource: src, virtualKey: c, keyDown: false)!
    d.post(tap: .cghidEventTap); usleep(3000); u.post(tap: .cghidEventTap); usleep(80_000) }
// bring the editor to the front and wait until it owns the front window (2 s), else stop without typing
for _ in 0..<20 where frontPid() != Int(pid) { AXUIElementSetAttributeValue(app, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
    NSRunningApplication(processIdentifier: pid)?.activate(); usleep(100_000) }
let on = curID(); let before = focusValue()
for ch in romaji { if let c = codes[ch] { key(c) } }
usleep(700_000); let mk = marked(); let afterKeys = focusValue()
// a screenshot with the marked text showing, for the eye: IMESHOT=<png>
if let shot = ProcessInfo.processInfo.environment["IMESHOT"] { let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    p.arguments = ["-x", "-R", ProcessInfo.processInfo.environment["IMERECT"] ?? "0,0,800,400", shot]; try? p.run(); p.waitUntilExit() }
key(36); usleep(700_000); let afterRet = focusValue()
print("source_at_keys=\(on) marked=\(mk) before=\(before) after_keys=\(afterKeys) after_return=\(afterRet)")
