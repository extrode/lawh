#!/usr/bin/env bash
# what: spec 011 T7 driver case on a real window: builds driver/field (one text field "Name") and runs it as a driven
#       window (`--ui-script`: real NSEvents). A click then "hi" must give 1 `control change` line, and a click then
#       Return one `control submit` line in the `--log-events` output. Then driver/field-drive drives the same scene in
#       process over kit.driver's MacHost: click and type "hi", toHaveValue("hi") and toHaveSelection(2, 2), then select
#       all and toHaveSelection(0, 2), read from the OS's AX tree. Needs this process to hold the Accessibility grant.
#       macOS only; the window is shown but never made active.
#       NOT RUN when written: the screen was locked.
#
#   BAYAN=<bayan with extern c> scripts/driver-field-macos.sh        # exit 0 = every case holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-field-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-field-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/field/kit ]] || ln -s ../../src/kit driver/field/kit
[[ -e driver/field-drive/kit ]] || ln -s ../../src/kit driver/field-drive/kit
dir=tmp/driver-field
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/field/main.byn -o "$dir/field" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-field: cannot build" >&2; exit 1; }
"$bayan" build driver/field-drive/main.byn -o "$dir/drive" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-field: cannot build the drive" >&2; exit 1; }

fail=0
# name|script|event line|count. text:<hex> types (6869 is "hi", one change); Return is text:0a ("\n").
for c in "type|click:5x5,text:6869|control change|1" "submit|click:5x5,text:0a|control submit|1"; do
  IFS='|' read -r name script want n <<<"$c"
  "$dir/field" --size 400x200 --ui-script "$script" --log-events >"$dir/$name.out" 2>&1 || { echo "driver-field: $name: the run failed" >&2; tail -5 "$dir/$name.out" >&2; fail=1; continue; }
  got=$(grep -c "^event $want " "$dir/$name.out" || true)
  if [[ "$got" == "$n" ]]; then echo "PASS $name: $got x $want"; else echo "FAIL $name: $got x $want, want $n" >&2; fail=1; fi
done
# toHaveValue / toHaveSelection over AX.
"$dir/drive" "$dir/field" || fail=1
exit "$fail"
