// what: the outside view scripts/parity-check-macos.sh compares Lawh and its twins by.
//
//   parity-probe ax <pid>                 the accessibility tree of <pid>'s first window, one `role|label` line per
//                                         node that has a label or is a control (label: AXTitle, else AXDescription,
//                                         else AXValue of static text), in tree order; waits up to 10 s for a window
//   parity-probe diff <a.png> <b.png>     `mean=<%> over=<%>`: the mean absolute channel difference of the two images
//                                         drawn at the smaller one's size, and the share of pixels off by more than 32
//                                         in any channel (0 = the same pixels)
//   parity-probe idle <pid> <seconds>     the CPU time <pid> used over the next <seconds>, in ms (`cpu_ms=<n>`)
import AppKit
import ApplicationServices

func fail(_ s: String) -> Never { FileHandle.standardError.write("parity-probe: \(s)\n".data(using: .utf8)!); exit(1) }
func attr(_ e: AXUIElement, _ a: String) -> AnyObject? { var v: AnyObject?; AXUIElementCopyAttributeValue(e, a as CFString, &v); return v }

let controls: Set<String> = ["AXButton", "AXCheckBox", "AXTextField", "AXTextArea", "AXList", "AXTable", "AXOutline",
                             "AXScrollBar", "AXProgressIndicator", "AXBusyIndicator", "AXSplitter", "AXImage", "AXMenuButton"]

func walk(_ e: AXUIElement, _ depth: Int, _ count: inout Int) {
    guard depth < 40, count < 3000 else { return }
    count += 1
    let role = attr(e, "AXRole") as? String ?? "?"
    var label = (attr(e, "AXTitle") as? String) ?? ""
    if label.isEmpty { label = (attr(e, "AXDescription") as? String) ?? "" }
    if label.isEmpty, role == "AXStaticText" { label = (attr(e, "AXValue") as? String) ?? "" }
    label = label.replacingOccurrences(of: "\n", with: " ")
    if !label.isEmpty || controls.contains(role) { print("\(role)|\(label)") }
    for child in (attr(e, "AXChildren") as? [AXUIElement]) ?? [] { walk(child, depth + 1, &count) }
}

func image(_ path: String) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fail("cannot read \(path)") }
    return img
}

func pixels(_ img: CGImage, _ w: Int, _ h: Int) -> [UInt8] {
    var buf = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    return buf
}

let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "" {
case "ax" where args.count == 3:
    guard AXIsProcessTrusted() else { fail("no Accessibility permission") }
    guard let pid = pid_t(args[2]) else { fail("bad pid") }
    let app = AXUIElementCreateApplication(pid)
    var window: AXUIElement?
    for _ in 0..<100 {
        if let w = (attr(app, "AXWindows") as? [AXUIElement])?.first { window = w; break }
        usleep(100_000)
    }
    guard let w = window else { fail("no window for \(pid)") }
    var n = 0
    walk(w, 0, &n)
case "diff" where args.count == 4:
    let a = image(args[2]), b = image(args[3])
    let w = min(a.width, b.width), h = min(a.height, b.height)
    let pa = pixels(a, w, h), pb = pixels(b, w, h)
    var sum = 0, over = 0
    for i in stride(from: 0, to: pa.count, by: 4) {
        var worst = 0
        for k in 0..<3 { let d = abs(Int(pa[i + k]) - Int(pb[i + k])); sum += d; worst = max(worst, d) }
        if worst > 32 { over += 1 }
    }
    print(String(format: "mean=%.2f over=%.2f", Double(sum) / Double(w * h * 3) / 2.55, Double(over) * 100 / Double(w * h)))
case "idle" where args.count == 4:
    guard let pid = pid_t(args[2]), let s = Double(args[3]) else { fail("bad arguments") }
    func cpu() -> UInt64 {
        var info = rusage_info_v2()
        let r = withUnsafeMutablePointer(to: &info) { p in
            p.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V2, $0) } }
        guard r == 0 else { fail("cannot read the CPU time of \(pid)") }
        return info.ri_user_time + info.ri_system_time
    }
    // ri_*_time are Mach absolute time units.
    var tb = mach_timebase_info_data_t(); mach_timebase_info(&tb)
    let c0 = cpu()
    usleep(UInt32(s * 1e6))
    let c1 = cpu()
    print(String(format: "cpu_ms=%.1f", Double(c1 - c0) * Double(tb.numer) / Double(tb.denom) / 1e6))
default:
    fail("usage: parity-probe ax <pid> | diff <a.png> <b.png> | idle <pid> <seconds>")
}
