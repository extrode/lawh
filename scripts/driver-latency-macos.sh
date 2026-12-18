#!/usr/bin/env bash
# what: spec 013 T15 real-window latency check (R1): builds driver/button, driver/field and demo/gallery and runs each
#       as a driven window with `--log-events` and a `--ui-script` (`wait:30` between steps), one process per pass:
#         click  driver/button, N x click:5x5      counted: `latency mouseDown` lines -> kind click
#         key    driver/field, tab then N x `text:61` (a) counted: `latency text` lines     -> kind key (a letter is a `text`
#                                                  event; the setup tab's `latency key` line is not counted)
#         focus  demo/gallery, N x tab             counted: `latency key` lines      -> kind focus
#       `mouseUp` and other lines are ignored. A `latency <kind> <us>us` line (FrameTrace.latency) is commit time less
#       the event's `NSEvent.timestamp`, written after the frame's `commit`. Prints per kind `kind=<k> n=<n> median_us=<m>
#       p95_us=<p> max_us=<x>`. Exit 1 if any kind's p95 is over --budget-us, or if a pass has n < runs (it names the
#       pass: some input drew no frame), 2 on usage error.
#       Why each input draws a frame: a click presses the button (pressed state) and releases it; a letter changes the
#       field's text; the gallery builds 22 controls (many focusable), so each Tab moves focus to another one and, past the last,
#       wraps to the first (still a different control), which redraws the ring.
#       Click point: the button is the root's first child in a sheet with no rules (driver/button), so no margin,
#       padding or offset: its box starts at (0, 0) and is the size of its "Save" label (four glyphs wide, one line
#       high at the initial font size), so (5, 5) lies inside it. scripts/driver-button-macos.sh clicks the same point and
#       expects a `control press`.
#       The number includes everything up to the end of `present`. On macOS `present` (NativeHost.show) sets the
#       layer's contents to a CPU bitmap image: it does not wait for vsync or acquire a drawable, so no display wait
#       is in the number; the compositor's own commit after the call is not in it either.
#       macOS only; the window is shown but never made active. Not run by the test suite (it posts input to a window).
#
#   BAYAN=<bayan with extern c> scripts/driver-latency-macos.sh [--runs N] [--budget-us US] [--build-only]
#   --runs N        inputs per kind (default 30; the focus pass needs N tabs, each a new control or a wrap)
#   --budget-us US  p95 limit per kind in microseconds (default 16667: one 60 Hz frame, provisional until the R1
#                   fraction is decided)
#   --build-only    build the drivers and stop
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
for d in button field; do
  "$bayan" build "driver/$d/main.byn" -o "$dir/$d" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-latency: cannot build driver/$d" >&2; exit 1; }
done
bash scripts/stamp-build.sh
"$bayan" build demo/gallery/main.byn -o "$dir/gallery" >>"$log" 2>&1 || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "driver-latency: cannot build demo/gallery" >&2; exit 1; }
bash scripts/stamp-build.sh --reset
[[ $build_only -eq 0 ]] || { echo "built $dir/button $dir/field $dir/gallery"; exit 0; }

# script <step> <count> [<setup>]: the steps joined by wait:30, after the setup
script() {
  local out=${3:-} i
  for ((i = 0; i < $2; i++)); do out+="${out:+,wait:30,}$1"; done
  echo "$out"
}

# pass <name> <program> <size> <script> <latency word>: runs one process, leaves the microseconds in $dir/<name>.us
pass() {
  timeout 120 "$dir/$2" --size "$3" --ui-script "$4" --log-events >"$dir/$1.out" 2>&1 || { echo "driver-latency: the $1 pass failed" >&2; tail -5 "$dir/$1.out" >&2; exit 1; }
  { grep -E "^trace [0-9]+ latency $5 [0-9]+us\$" "$dir/$1.out" || true; } | awk '{ sub(/us$/, "", $5); print $5 }' | sort -n >"$dir/$1.us"
}

pass click button 400x200 "$(script click:5x5 "$runs")" mouseDown
pass key field 400x200 "$(script text:61 "$runs" tab)" text
pass focus gallery 900x640 "$(script tab "$runs")" key

fail=0
for name in click key focus; do
  awk -v kind="$name" -v runs="$runs" -v budget="$budget" '
    { a[NR] = $1 }
    END {
      n = NR
      if (n == 0) { printf "kind=%s n=0 median_us=- p95_us=- max_us=-\n", kind; print "driver-latency: pass " kind " drew no frame for any input" > "/dev/stderr"; exit 1 }
      p = int(0.95 * n); if (p < 0.95 * n) p++
      printf "kind=%s n=%d median_us=%d p95_us=%d max_us=%d\n", kind, n, a[int((n + 1) / 2)], a[p], a[n]
      bad = 0
      if (n < runs) { printf "driver-latency: pass %s drew a frame for %d of %d inputs\n", kind, n, runs > "/dev/stderr"; bad = 1 }
      if (a[p] > budget) bad = 1
      exit bad
    }' "$dir/$name.us" || fail=1
done
exit "$fail"
