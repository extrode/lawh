#!/usr/bin/env bash
# what: spec 013 T12 driver case on a real window: builds driver/button (one button "Save") and runs it as a driven
#       window with `--log-events` and one key step (`--ui-script tab`). The frame trace (R12) must reach stdout: at
#       least one `trace <n> paint <us>us` line and one `trace <n> commit <us>us` line. macOS only; the window is
#       shown but never made active.
#
#   BAYAN=<bayan with extern c> scripts/driver-trace-macos.sh        # exit 0 = both lines present
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-trace-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-trace-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/driver-trace
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/button/main.byn -o "$dir/button" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-trace: cannot build" >&2; exit 1; }

timeout 60 "$dir/button" --size 400x200 --ui-script tab --log-events >"$dir/trace.out" 2>&1 || { echo "driver-trace: the run failed" >&2; tail -5 "$dir/trace.out" >&2; exit 1; }
fail=0
for w in paint commit; do
  if grep -Eq "^trace [0-9]+ $w [0-9]+us\$" "$dir/trace.out"; then echo "PASS $w"; else echo "FAIL no trace $w line" >&2; fail=1; fi
done
grep '^trace ' "$dir/trace.out" | head -10
exit "$fail"
