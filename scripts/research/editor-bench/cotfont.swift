// what: print Menlo 13 as NSKeyedArchiver data in hex, for `defaults write com.coteditor.CotEditor font -data` (r2-bench.sh fairness).
// use:  swiftc -O cotfont.swift -o $R/bench/bin/cotfont; cotfont
import AppKit
let f = NSFont(name: "Menlo", size: 13)!
let d = try! NSKeyedArchiver.archivedData(withRootObject: f, requiringSecureCoding: true)
FileHandle.standardOutput.write(d.map { String(format: "%02x", $0) }.joined().data(using: .utf8)!)
