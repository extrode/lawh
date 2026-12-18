#!/usr/bin/env bash
# what: spec 012 T18 on a real window. 1. The OS path: driver/locale run with `--print-locale -AppleLanguages "(ar)"
#       -AppleLocale ar_SA` must print languages starting with `ar` and region `SA` (CFPreferences reads the argument
#       domain; the user's preferences are not written). 2. The live change: driver/locale-drive drives driver/locale in
#       process over kit.driver's MacHost: click the button, `locale ar`, then from the OS's AX tree the Arabic titles,
#       the start-aligned heading on the right half and focus still on the button; `locale en` and back. Needs this
#       process to hold the Accessibility grant. macOS only; the window is shown but never made active.
#
#   BAYAN=<bayan with extern c> scripts/driver-locale-macos.sh        # exit 0 = every check holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-locale-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-locale-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/locale/kit ]] || ln -s ../../src/kit driver/locale/kit
[[ -e driver/locale-drive/kit ]] || ln -s ../../src/kit driver/locale-drive/kit
dir=tmp/driver-locale
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/locale/main.byn -o "$dir/locale" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-locale: cannot build" >&2; exit 1; }
"$bayan" build driver/locale-drive/main.byn -o "$dir/drive" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-locale: cannot build the drive" >&2; exit 1; }

failed=0
line=$("$dir/locale" --print-locale -AppleLanguages "(ar)" -AppleLocale ar_SA)
echo "print-locale -> $line"
if [[ "$line" =~ ^languages=ar(,|\ ) ]]; then echo "PASS os: languages start with ar"; else echo "FAIL os: languages start with ar"; failed=1; fi
if [[ "$line" =~ \ region=SA$ ]]; then echo "PASS os: region is SA"; else echo "FAIL os: region is SA"; failed=1; fi

"$dir/drive" "$dir/locale" "$root/driver/locale/locales" || failed=1
exit $failed
