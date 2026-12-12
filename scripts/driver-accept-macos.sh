#!/usr/bin/env bash
# what: spec 007 acceptance 2 to 4 (T14): builds the acceptance scene (demo/driver-accept/main.byn) and
#       driver/accept/main.byn, which drives the scene in process over kit.driver's MacHost: clicks Go (enabled when
#       the bar's animation ends) with no sleep and checks the trace's click went on the first frame with Go enabled;
#       clicks the two buttons named "Same" and checks the `ambiguous` failure names both; reads the app's
#       AXFocusedUIElement from the OS as focus moves field -> Go -> field -> Go. The trace viewer goes to
#       tmp/driver-accept/trace.html and must hold the click step. VoiceOver speech is not checked here (by hand).
#       Needs this process to hold the Accessibility grant. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-accept-macos.sh        # exit 0 = every check passed
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-accept-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-accept-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/driver-accept
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-accept: cannot build $1" >&2; exit 1; }; }
build demo/driver-accept/main.byn "$dir/scene"
build driver/accept/main.byn "$dir/accept"
trace=$dir/trace.html
rm -f "$trace"
status=0
"$dir/accept" "$dir/scene" "$trace" || status=$?
[[ -s "$trace" ]] || { echo "driver-accept: trace: $trace is missing or empty" >&2; exit 1; }
grep -q '"action": *"click"' "$trace" || { echo "driver-accept: trace: no click step" >&2; exit 1; }
echo "trace: $trace, $(wc -c <"$trace" | tr -d ' ') bytes"
exit "$status"
