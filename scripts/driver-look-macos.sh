#!/usr/bin/env bash
# what: spec 011 T7 driver case on a real window: builds driver/look (the look scene) and driver/look-drive, which
#       drives it in process over kit.driver's MacHost: a double click on the first word of the text area "Notes"
#       must give toHaveSelection(0, 3), a triple click there toHaveSelection(0, 7), read from the OS's AX tree.
#       (--driver and --ui-script exclude each other, so the clicks are the driver's own `click` with a click count:
#       the same real mouse events `--ui-script click:XxY*N` posts.) Needs this process to hold the Accessibility
#       grant. macOS only; the window is shown but never made active.
#
#   BAYAN=<bayan with extern c> scripts/driver-look-macos.sh        # exit 0 = every case holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-look-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-look-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/look/kit ]] || ln -s ../../src/kit driver/look/kit
[[ -e driver/look-drive/kit ]] || ln -s ../../src/kit driver/look-drive/kit
dir=tmp/driver-look
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/look/main.byn -o "$dir/look" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-look: cannot build" >&2; exit 1; }
"$bayan" build driver/look-drive/main.byn -o "$dir/drive" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-look: cannot build the drive" >&2; exit 1; }
"$dir/drive" "$dir/look"
