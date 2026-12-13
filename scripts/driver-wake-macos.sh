#!/usr/bin/env bash
# what: spec 013 T4 real-window wake check: builds driver/wake (a 200 by 100 window, a compute task served with
#       `macWaker`, the UI waiting with no cap) and runs it under `timeout 20`. Passes when there are exactly 5
#       `wake-latency` lines, each under 30 (ms), and 6 `result 42` lines (the first wake is a
#       `wake-warmup` line, not judged). Prints the latencies. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-wake-macos.sh        # exit 0 = every wake was prompt
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-wake-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-wake-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/wake/kit ]] || ln -s ../../src/kit driver/wake/kit
dir=tmp/driver-wake
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/wake/main.byn -o "$dir/wake" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-wake: cannot build" >&2; exit 1; }

timeout 20 "$dir/wake" >"$dir/run.out" 2>&1 || { echo "driver-wake: the run failed" >&2; tail -5 "$dir/run.out" >&2; exit 1; }
lat=$(grep '^wake-latency ' "$dir/run.out" | awk '{print $2}' || true)
n=$(grep -c '^wake-latency ' "$dir/run.out" || true)
r=$(grep -c '^result 42$' "$dir/run.out" || true)
warm=$(grep '^wake-warmup ' "$dir/run.out" | awk '{print $2}' || true)
echo "warm-up (ms, not judged): $warm; latencies (ms): $(echo $lat)"
fail=0
[[ "$n" -eq 5 && "$r" -eq 6 ]] || { echo "FAIL: $n wake-latency lines, $r result lines, want 5 and 6" >&2; fail=1; }
for l in $lat; do
  [[ "$l" -lt 30 ]] || { echo "FAIL: latency $l ms, want under 30" >&2; fail=1; }
done
[[ "$fail" -eq 0 ]] && echo "PASS wake"
exit "$fail"
