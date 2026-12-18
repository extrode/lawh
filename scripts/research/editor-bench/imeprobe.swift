// what: Japanese IME check for one editor window, in one process: select Kotoeri Romaji with TISSelectInputSource and
//       wait until it is the current source, post the romaji keys (HID tap, the editor in front), read the focused
//       element's AX value (and AXMarkedTextRange where the app exposes it) after the keys and after Return, then
//       select the previous source (U.S.), disable Kotoeri, and print the source that is current at the end.
// use:  imeprobe <pid> nihon     prints: source_on=<id> marked=<AX marked range or -> before=<value excerpt>
//                                after_keys=<excerpt> after_return=<excerpt> source_end=<id>
import AppKit
import Carbon
let a = CommandLine.arguments; let pid = pid_t(a[1])!; let romaji = a.count > 2 ? a[2] : "nihon"
let jp = "com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese", us = "com.apple.keylayout.US"
func find(_ id: String) -> TISInputSource? {
    (TISCreateInputSourceList([kTISPropertyInputSourceID as String: id] as CFDictionary, true)?.takeRetainedValue() as? [TISInputSource])?.first }
func curID() -> String { let c = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
    guard let p = TISGetInputSourceProperty(c, kTISPropertyInputSourceID) else { return "?" }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String }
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
    let d = CGEvent(keyboardEventSource: src, virtualKey: c, keyDown: true)!, u = CGEvent(keyboardEventSource: src, virtualKey: c, keyDown: false)!
    d.postToPid(pid); usleep(3000); u.postToPid(pid); usleep(60_000) }
let prev = curID()
func restore() { if let u = find(prev == jp ? us : prev) ?? find(us) { TISSelectInputSource(u) }
    usleep(300_000); if let s = find(jp) { TISDisableInputSource(s) } }
guard let s = find(jp) else { print("imeprobe: no \(jp)"); exit(3) }
TISEnableInputSource(s); usleep(300_000); TISSelectInputSource(s)
var on = curID(); for _ in 0..<30 where on != jp { usleep(100_000); TISSelectInputSource(s); on = curID() }
// selecting a source from a terminal-launched tool can bring the terminal forward: put the editor back in front via AX
AXUIElementSetAttributeValue(app, kAXFrontmostAttribute as CFString, kCFBooleanTrue); usleep(700_000)
let before = focusValue()
for ch in romaji { if let c = codes[ch] { key(c) } }
usleep(600_000); let mk = marked(); let afterKeys = focusValue()
key(36); usleep(600_000); let afterRet = focusValue()
restore(); usleep(300_000)
print("front_at_keys=\(frontAtKeys == Int(pid) ? "editor" : String(frontAtKeys)) source_on=\(on) marked=\(mk) before=\(before) after_keys=\(afterKeys) after_return=\(afterRet) source_end=\(curID())")
