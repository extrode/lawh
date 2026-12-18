#!/usr/bin/env bash
# what: spec 011 T9 driver case on a real window: builds driver/split (one horizontal split view, 400 by 200 points,
#       its divider in the middle: x 196 to 204) and runs it as a driven window (`--ui-script`: real NSEvents). A drag
#       of the divider from x 200 to x 260 must give at least 1 `control split` line in the `--log-events` output, and
#       Tab then two Right arrows at least 2.
#       Needs this process to hold the Accessibility grant and an unlocked screen. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-split-macos.sh        # exit 0 = every case holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-split-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-split-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/split/kit ]] || ln -s ../../src/kit driver/split/kit
dir=tmp/driver-split
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/split/main.byn -o "$dir/split" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-split: cannot build" >&2; exit 1; }

fail=0
# name|script|least `control split` lines.
for c in "drag|drag:200x100-260x100|1" "keys|tab,right,right|2"; do
  IFS='|' read -r name script want <<<"$c"
  "$dir/split" --size 400x200 --ui-script "$script" --log-events >"$dir/$name.out" 2>&1 || { echo "driver-split: $name: the run failed" >&2; tail -5 "$dir/$name.out" >&2; fail=1; continue; }
  got=$(grep -c '^event control split ' "$dir/$name.out" || true)
  if [[ "$got" -ge "$want" ]]; then echo "PASS $name: $got split"; else echo "FAIL $name: $got split lines, want at least $want" >&2; fail=1; fi
done
exit "$fail"
