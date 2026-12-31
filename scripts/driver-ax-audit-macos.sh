#!/usr/bin/env bash
# what: spec 023 T14 (R36) real-window accessibility audit: builds demo/gallery and driver/ax-audit, launches the
#       gallery in process over kit.driver's MacHost, and runs AxRules.all() (X1-X12) over its live macOS AX tree at
#       launch and after a Tab press (checking X2/X3 focus). Needs Accessibility permission for this process; macOS
#       only; the window is shown without activating it (works on-screen and under with-screen.sh --watching).
#
#   BAYAN=<bayan with extern c> scripts/driver-ax-audit-macos.sh       # 0 = all rules pass, 1 = fault, 2 = cannot run
#   LAWH_GALLERY=<built gallery> scripts/driver-ax-audit-macos.sh      # audit that binary instead of building one
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-ax-audit-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-$(command -v bayan || true)}
[[ -n "$bayan" ]] || { echo "driver-ax-audit-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }
screen=$(osascript -l JavaScript -e 'ObjC.import("CoreGraphics");
  const s = ObjC.deepUnwrap(ObjC.castRefToObject($.CGSessionCopyCurrentDictionary())) || {};
  `${$.CGDisplayIsAsleep($.CGMainDisplayID())} ${s.CGSSessionScreenIsLocked ? 1 : 0}`' 2>/dev/null || echo "? ?")
case $screen in
  "0 0") ;;
  "1 "*) echo "driver-ax-audit-macos.sh: the display is asleep; wake it and rerun" >&2; exit 2 ;;
  *" 1") echo "driver-ax-audit-macos.sh: the screen is locked; unlock it and rerun" >&2; exit 2 ;;
  *) echo "driver-ax-audit-macos.sh: cannot read the display state ($screen); running anyway" >&2 ;;
esac

[[ -e driver/ax-audit/kit ]] || ln -s ../../src/kit driver/ax-audit/kit
dir=tmp/driver-ax-audit
mkdir -p "$dir"
log=$dir/build.log
: >"$log"

app=${LAWH_GALLERY:-}
if [[ -z "$app" ]]; then
  bash scripts/stamp-build.sh
  "$bayan" build demo/gallery/main.byn -o "$dir/gallery" >>"$log" 2>&1 || {
    bash scripts/stamp-build.sh --reset
    tail -30 "$log" >&2
    echo "driver-ax-audit: cannot build the gallery" >&2
    exit 1
  }
  bash scripts/stamp-build.sh --reset
  app=$dir/gallery
fi
"$bayan" build driver/ax-audit/main.byn -o "$dir/ax-audit" >>"$log" 2>&1 || {
  tail -30 "$log" >&2
  echo "driver-ax-audit: cannot build driver/ax-audit" >&2
  exit 1
}
"$dir/ax-audit" "$app" --locales src/demos/gallery/locales
