#!/usr/bin/env bash
# what: spec 013 T11 real-window hang check: builds driver/hang (a 200 by 100 window, the watchdog thread every 20 ms
#       with a 200 ms limit, one handler that loops 700 ms) and runs it under `timeout 60`. Passes when stderr has a
#       line starting `hang ` and ending ` (stuck)`, stdout has `alive <beats>` with beats >= 1 and the exit is 0
#       (the report came and nothing was killed). macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-hang-macos.sh        # exit 0 = reported and alive
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-hang-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-hang-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/hang/kit ]] || ln -s ../../src/kit driver/hang/kit
dir=tmp/driver-hang
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/hang/main.byn -o "$dir/hang" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-hang: cannot build" >&2; exit 1; }

status=0
timeout 60 "$dir/hang" >"$dir/run.out" 2>"$dir/run.err" || status=$?
fail=0
grep -q '^hang .* (stuck)$' "$dir/run.err" || { echo "FAIL: no \`hang … (stuck)\` line on stderr" >&2; fail=1; }
beats=$(sed -n 's/^alive \([0-9][0-9]*\)$/\1/p' "$dir/run.out" | head -1)
[[ -n "$beats" && "$beats" -ge 1 ]] || { echo "FAIL: no \`alive <beats>\` line with beats >= 1 on stdout" >&2; fail=1; }
[[ "$status" -eq 0 ]] || { echo "FAIL: exit $status, want 0" >&2; fail=1; }
echo "stderr: $(grep -m1 '^hang ' "$dir/run.err" || true)"
echo "stdout: $(grep -m1 '^alive ' "$dir/run.out" || true)"
[[ "$fail" -eq 0 ]] && echo "PASS hang"
exit "$fail"
