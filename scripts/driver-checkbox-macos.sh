#!/usr/bin/env bash
# what: spec 011 T6 driver case on a real window: builds driver/checkbox (one checkbox "Wrap") and runs it as a
#       driven window (`--ui-script`: real NSEvents). A click, Tab then Space, and a click then Space must give
#       exactly 1, 1 and 2 `control change` lines in the `--log-events` output (one change per click, one per Space).
#       Then driver/checkbox-drive drives the same scene in process over kit.driver's MacHost: toBeChecked(false)
#       at start, toBeChecked after a click on "Wrap", toBeChecked(false) after Space, read from the OS's AX tree.
#       Needs this process to hold the Accessibility grant. macOS only; the window is shown but never made active.
#
#   BAYAN=<bayan with extern c> scripts/driver-checkbox-macos.sh        # exit 0 = every case holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-checkbox-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-checkbox-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/checkbox/kit ]] || ln -s ../../src/kit driver/checkbox/kit
[[ -e driver/checkbox/demos ]] || ln -s ../../src/demos driver/checkbox/demos
[[ -e driver/checkbox-drive/kit ]] || ln -s ../../src/kit driver/checkbox-drive/kit
dir=tmp/driver-checkbox
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/checkbox/main.byn -o "$dir/checkbox" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-checkbox: cannot build" >&2; exit 1; }
"$bayan" build driver/checkbox-drive/main.byn -o "$dir/drive" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-checkbox: cannot build the drive" >&2; exit 1; }

fail=0
# name|script|changes. text:20 is Space.
for c in "click|click:5x5|1" "key|tab,text:20|1" "click-then-key|click:5x5,text:20|2"; do
  IFS='|' read -r name script want <<<"$c"
  "$dir/checkbox" --size 400x200 --ui-script "$script" --log-events >"$dir/$name.out" 2>&1 || { echo "driver-checkbox: $name: the run failed" >&2; tail -5 "$dir/$name.out" >&2; fail=1; continue; }
  got=$(grep -c '^event control change ' "$dir/$name.out" || true)
  if [[ "$got" == "$want" ]]; then echo "PASS $name: $got change"; else echo "FAIL $name: $got changes, want $want" >&2; fail=1; fi
done
# toBeChecked over AX: click ticks, Space clears.
"$dir/drive" "$dir/checkbox" || fail=1
exit "$fail"
