#!/usr/bin/env bash
# what: spec 013 T15 real-window latency check (R1): builds driver/button and runs it as a driven window three times,
#       one process per pass, each with `--log-events` and a `--ui-script` (`wait:30` between steps):
#         clicks  N x click:20x12 on the button           counted: `latency mouseDown` lines  -> kind click
#         keys    tab, then N x space (presses the button) counted: `latency key` lines          -> kind key
#         tabs    N x tab                                  counted: `latency key` lines          -> kind focus
#       (the keys pass's setup tab is not counted: the first `latency key` line is dropped). `mouseUp` and `text`
#       lines are ignored. A `latency <kind> <us>us` line (FrameTrace.latency) is commit time less the event's
#       `NSEvent.timestamp`, written after the frame's `commit`. Prints per kind `kind=<k> n=<n> median_us=<m>
#       p95_us=<p> max_us=<x>`; an `n` under the runs means some inputs drew no frame (their line is kept for the next
#       frame, so it is later and longer). Exit 1 if any kind's p95 is over --budget-us, 2 on usage error.
#       The number includes everything up to the end of `present`. On macOS `present` (NativeHost.show) sets the
#       layer's contents to a CPU bitmap image: it does not wait for vsync or acquire a drawable, so no display wait
#       is in the number; the compositor's own commit after the call is not in it either.
#       macOS only; the window is shown but never made active. Not run by the test suite (it posts input to a window).
#
#   BAYAN=<bayan with extern c> scripts/driver-latency-macos.sh [--runs N] [--budget-us US] [--build-only]
#   --runs N        inputs per kind (default 30)
#   --budget-us US  p95 limit per kind in microseconds (default 16667: one 60 Hz frame, provisional until the R1
#                   fraction is decided)
#   --build-only    build the driver and stop
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
usage() { echo "driver-latency-macos.sh: $1" >&2; echo "usage: driver-latency-macos.sh [--runs N] [--budget-us US] [--build-only]" >&2; exit 2; }
[[ "$(uname)" == Darwin ]] || { echo "driver-latency-macos.sh: macOS only" >&2; exit 2; }
runs=30
budget=16667
build_only=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --runs) [[ $# -ge 2 && "$2" =~ ^[1-9][0-9]*$ ]] || usage "--runs needs a positive number"; runs=$2; shift 2 ;;
    --budget-us) [[ $# -ge 2 && "$2" =~ ^[0-9]+$ ]] || usage "--budget-us needs a number"; budget=$2; shift 2 ;;
    --build-only) build_only=1; shift ;;
    *) usage "unknown argument $1" ;;
  esac
done
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-latency-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/driver-latency
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/button/main.byn -o "$dir/button" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-latency: cannot build" >&2; exit 1; }
[[ $build_only -eq 0 ]] || { echo "built $dir/button"; exit 0; }

# script <step> <count> [<setup>]: the steps joined by wait:30, after the setup
script() {
  local out=${3:-} i
  for ((i = 0; i < $2; i++)); do out+="${out:+,wait:30,}$1"; done
  echo "$out"
}

# pass <name> <script> <latency word> <skip>: runs one process, leaves the microseconds in $dir/<name>.us
pass() {
  timeout 120 "$dir/button" --size 400x200 --ui-script "$2" --log-events >"$dir/$1.out" 2>&1 || { echo "driver-latency: the $1 pass failed" >&2; tail -5 "$dir/$1.out" >&2; exit 1; }
  { grep -E "^trace [0-9]+ latency $3 [0-9]+us\$" "$dir/$1.out" || true; } | awk -v skip="$4" 'NR > skip { sub(/us$/, "", $5); print $5 }' | sort -n >"$dir/$1.us"
}

pass click "$(script click:20x12 "$runs")" mouseDown 0
pass key "$(script space "$runs" tab)" key 1
pass focus "$(script tab "$runs")" key 0

fail=0
for k in click:click key:key focus:focus; do
  name=${k%%:*}
  awk -v kind="${k##*:}" -v runs="$runs" -v budget="$budget" '
    { a[NR] = $1 }
    END {
      n = NR
      if (n == 0) { printf "kind=%s n=0 median_us=- p95_us=- max_us=-\n", kind; exit 3 }
      p = int(0.95 * n); if (p < 0.95 * n) p++
      printf "kind=%s n=%d median_us=%d p95_us=%d max_us=%d\n", kind, n, a[int((n + 1) / 2)], a[p], a[n]
      if (n < runs) printf "driver-latency: %s drew a frame for %d of %d inputs\n", kind, n, runs > "/dev/stderr"
      exit (a[p] > budget) ? 1 : 0
    }' "$dir/$name.us" || fail=1
done
exit "$fail"
