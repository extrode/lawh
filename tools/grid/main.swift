// Prints the cells tests/control-grid-data.test.byn checks, with their UTF-8 bytes in hex (spec 017 T3). Headless:
//   swiftc -O -o /tmp/gd ~/Developer/extrode.com/research/grids/common/Data.swift tools/grid/main.swift && /tmp/gd
let samples: [(Int, Int)] = [(0,0),(0,7),(3,16),(39,10),(1,1),(2,2),(3,3),(4,4),(5,5),(6,6),(7,7),(8,8),(9,9),(10,10),(999_999,11),(123_456,12),(654_321,13),(42,14),(77,15),(5_000_000,16),(9_999_999,17),(31_337,18),(271_828,19)]
for (r, c) in samples {
  let t = cellText(r, c)
  print("(\(r), \(c), \"\(t)\", \"\(t.utf8.map { String(format: "%02x", $0) }.joined())\")")
}
