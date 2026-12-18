#!/usr/bin/env bash
# what: spec 011 T8 driver case on a real window: builds driver/scroll (one standalone vertical scroll bar, 20 by 200
#       points at the window's left edge, over an app-owned model of 1000 points in a 200 point viewport) and runs it
#       as a driven window (`--ui-script`: real NSEvents). A pixel wheel scroll over the bar must give at least 1
#       `control scroll` line in the `--log-events` output, and a drag of the thumb from y 10 to y 60 at least 1.
#       Needs this process to hold the Accessibility grant and an unlocked screen. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-scroll-macos.sh        # exit 0 = every case holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-scroll-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-scroll-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/scroll/kit ]] || ln -s ../../src/kit driver/scroll/kit
dir=tmp/driver-scroll
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/scroll/main.byn -o "$dir/scroll" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-scroll: cannot build" >&2; exit 1; }

fail=0
# name|script. The bar is at x 0..20, y 0..200; its thumb starts at the top (a fifth of the track, 40 points).
for c in "wheel|scroll:0x-30@10x50" "drag|drag:10x10-10x60"; do
  IFS='|' read -r name script <<<"$c"
  "$dir/scroll" --size 400x200 --ui-script "$script" --log-events >"$dir/$name.out" 2>&1 || { echo "driver-scroll: $name: the run failed" >&2; tail -5 "$dir/$name.out" >&2; fail=1; continue; }
  got=$(grep -c '^event control scroll ' "$dir/$name.out" || true)
  if [[ "$got" -ge 1 ]]; then echo "PASS $name: $got scroll"; else echo "FAIL $name: no scroll line" >&2; fail=1; fi
done
exit "$fail"
