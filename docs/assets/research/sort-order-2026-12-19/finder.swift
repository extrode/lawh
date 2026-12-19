import Foundation
let names = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8).split(separator: "\n").map(String.init)
for n in names.sorted(by: { $0.localizedStandardCompare($1) == .orderedAscending }) { print(n) }
