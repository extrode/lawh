// what: wait until a process owning name OWNER has an on-screen window at least 200x200 pt, then print the ms elapsed
//       since START_MS (epoch ms) and the pid. Used by open-bench.sh as the "window shown" mark.
// use:  winwait <owner-name> <start-epoch-ms> [timeout-s]      owner "pid=N" matches windows of that process only
import CoreGraphics
import Foundation
let a = CommandLine.arguments
let owner = a[1]; let wantPid = owner.hasPrefix("pid=") ? Int(owner.dropFirst(4)) : nil; let start = Double(a[2])!; let timeout = a.count > 3 ? Double(a[3])! : 60
let deadline = Date().timeIntervalSince1970 + timeout
while Date().timeIntervalSince1970 < deadline {
    if let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] {
        for w in list {
            guard let o = w[kCGWindowOwnerName as String] as? String, wantPid != nil || o == owner,
                  wantPid == nil || (w[kCGWindowOwnerPID as String] as? Int) == wantPid,
                  let b = w[kCGWindowBounds as String] as? [String: Any],
                  let h = b["Height"] as? Double, let wd = b["Width"] as? Double, h >= 200, wd >= 200,
                  let pid = w[kCGWindowOwnerPID as String] as? Int else { continue }
            let now = Date().timeIntervalSince1970 * 1000
            print(String(format: "%.0f %d", now - start, pid)); exit(0)
        }
    }
    usleep(5000)
}
print("timeout"); exit(1)
