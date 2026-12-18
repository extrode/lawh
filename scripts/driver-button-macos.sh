#!/usr/bin/env bash
# what: spec 011 T5 driver case on a real window: builds driver/button (one button "Save") and runs it as a driven
#       window (`--ui-script`: real NSEvents) three times. A click at the button, Tab then Space, and a click then
#       Space must give exactly 1, 1 and 2 `control press` lines in the `--log-events` output (R7a: one press per
#       click, one per key). macOS only; the window is shown but never made active.
#
#   BAYAN=<bayan with extern c> scripts/driver-button-macos.sh        # exit 0 = every case holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-button-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-button-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/driver-button
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/button/main.byn -o "$dir/button" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-button: cannot build" >&2; exit 1; }

fail=0
# name|script|presses. text:20 is Space.
for c in "click|click:5x5|1" "key|tab,text:20|1" "click-then-key|click:5x5,text:20|2"; do
  IFS='|' read -r name script want <<<"$c"
  "$dir/button" --size 400x200 --ui-script "$script" --log-events >"$dir/$name.out" 2>&1 || { echo "driver-button: $name: the run failed" >&2; tail -5 "$dir/$name.out" >&2; fail=1; continue; }
  got=$(grep -c '^event control press ' "$dir/$name.out" || true)
  if [[ "$got" == "$want" ]]; then echo "PASS $name: $got press"; else echo "FAIL $name: $got presses, want $want" >&2; fail=1; fi
done
exit "$fail"
