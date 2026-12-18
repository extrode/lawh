// what: every short text an app's windows show through AX (static texts, text fields' values, titles, descriptions,
//       help), one per line as role: text, for reading a find bar's match or replace count. Long values (the
//       document) are cut to 60 chars and marked with their length.
// use:  axtexts <pid> [filter-regex]
import AppKit
let a = CommandLine.arguments; let app = AXUIElementCreateApplication(pid_t(a[1])!)
let re = a.count > 2 ? try! NSRegularExpression(pattern: a[2]) : nil
func attr(_ e: AXUIElement, _ n: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil }
var seen = Set<String>(), n = 0
func walk(_ e: AXUIElement, _ d: Int) {
    guard d < 40, n < 20000 else { return }; n += 1
    let role = attr(e, kAXRoleAttribute) as? String ?? "?"
    for k in [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute] {
        guard var s = attr(e, k) as? String, !s.isEmpty else { continue }
        if s.count > 60 { s = String(s.prefix(60)) + "…(\(s.count) chars)" }
        let line = "\(role): \(s.replacingOccurrences(of: "\n", with: "⏎"))"
        if let re, re.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) == nil { continue }
        if seen.insert(line).inserted { print(line) } }
    for c in (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { walk(c, d + 1) }
}
for w in (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [] { walk(w, 0) }
