#!/bin/bash
# what: data grid research (docs/architecture/015): builds and benches the native candidates in
#       ~/Developer/extrode.com/research/grids (NSTableView, NSTableView with frame cells, SwiftUI Table, the CoreText prototype,
#       egui). Each app drives its own scroll off CADisplayLink (egui: per frame) and prints one JSON line.
# use:  scripts/research/grid-bench/native-bench.sh [rows] [name ...]   (rows 1000000 default; screen awake and unlocked)
set -uo pipefail
GRIDS="${GRIDS:-$HOME/Developer/extrode.com/research/grids}"
ROWS="${1:-1000000}"; shift || true
NAMES="${*:-nstableview nstableview-fast coretext-proto egui swiftui-table}"
for n in $NAMES; do
  case "$n" in
    nstableview) "$GRIDS/nstableview/build.sh" && BENCH=1 ROWS=$ROWS caffeinate -dimsu "$GRIDS/nstableview/grid-nstableview" ;;
    nstableview-fast) "$GRIDS/nstableview/build.sh" && BENCH=1 FAST=1 ROWS=$ROWS caffeinate -dimsu "$GRIDS/nstableview/grid-nstableview" ;;
    coretext-proto) "$GRIDS/coretext-proto/build.sh" && BENCH=1 ROWS=$ROWS caffeinate -dimsu "$GRIDS/coretext-proto/grid-coretext" ;;
    swiftui-table) "$GRIDS/swiftui-table/build.sh"
      # SwiftUI Table does not finish its bench at 1M rows in 5 minutes; past 100k it is capped there
      r=$ROWS; [ "$r" -gt 100000 ] && r=100000
      BENCH=1 ROWS=$r timeout 600 caffeinate -dimsu "$GRIDS/swiftui-table/grid-swiftui" 2>/dev/null || echo "{\"name\":\"swiftui-table\",\"rows\":$r,\"error\":\"timeout\"}" ;;
    egui) (cd "$GRIDS/egui" && cargo build --release -q) && {
      j=$(/usr/bin/time -l env BENCH=1 ROWS=$ROWS "$GRIDS/egui/target/release/grid-egui" 2>/tmp/egui-time.txt)
      peak=$(awk '/peak memory footprint/ {printf "%.1f", $1/1048576}' /tmp/egui-time.txt)
      echo "${j%\}},\"peakMB\":$peak}"; } ;;
  esac
done
