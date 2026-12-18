#!/usr/bin/env bash
# what: spec 011 T13 driver case on a real window: builds driver/list (a list of 1000 rows, 20 points each, in a 400
#       by 200 window, its block bar at the right edge) and runs it as a driven window (`--ui-script`: real NSEvents).
#       A pixel wheel scroll over the rows must give at least 1 `control scroll` line in the `--log-events` output; a
#       click on a row and then Down exactly 2 `control select` lines. Then driver/list/drive drives the same scene in
#       process over kit.driver's MacHost: toHaveCount(19) on the rows at the start, after a scroll and after a
#       selection. Needs this process to hold the Accessibility grant and an unlocked screen. macOS only.
#       NOT RUN when written: the screen was locked.
#
#   BAYAN=<bayan with extern c> scripts/driver-list-macos.sh        # exit 0 = every case holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-list-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-list-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/list/kit ]] || ln -s ../../src/kit driver/list/kit
[[ -e driver/list/drive/kit ]] || ln -s ../../../src/kit driver/list/drive/kit
dir=tmp/driver-list
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/list/main.byn -o "$dir/list" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-list: cannot build" >&2; exit 1; }
"$bayan" build driver/list/drive/main.byn -o "$dir/drive" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-list: cannot build the drive" >&2; exit 1; }

fail=0
# name|script|event line|count. Rows are 20 points tall from y 0; the bar is at x 388..400.
for c in "wheel|scroll:0x-60@100x100|control scroll|1" "select|click:100x50,down|control select|2"; do
  IFS='|' read -r name script want n <<<"$c"
  "$dir/list" --size 400x200 --ui-script "$script" --log-events >"$dir/$name.out" 2>&1 || { echo "driver-list: $name: the run failed" >&2; tail -5 "$dir/$name.out" >&2; fail=1; continue; }
  got=$(grep -c "^event $want " "$dir/$name.out" || true)
  if [[ "$name" == wheel && "$got" -ge "$n" ]] || [[ "$got" == "$n" ]]; then echo "PASS $name: $got x $want"; else echo "FAIL $name: $got x $want, want $n" >&2; fail=1; fi
done
# toHaveCount over AX, with a scroll and a selection between.
"$dir/drive" "$dir/list" || fail=1
exit "$fail"
