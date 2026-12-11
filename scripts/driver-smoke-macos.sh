#!/usr/bin/env bash
# what: spec 007 acceptance 1 through lawh-driver (T11): builds the caret demo, lawh-driver (scripts/build-driver.sh)
#       and driver/smoke/main.byn, then the smoke program launches the demo through the subprocess client, finds the
#       text field by role textInput, presses ⌘→, types "abc" and checks the field's accessible value ends in "abc".
#       The launch asks for a trace: the driver writes it to tmp/driver-smoke/trace.html, which must be non-empty, be
#       the viewer page tools/driver/gen-viewer.byn generates (its --check passes) with the trace JSON in its slot,
#       and hold both actions.
#       Needs this process to hold the Accessibility grant (System Settings > Privacy & Security > Accessibility);
#       without it the driver answers `untrusted` and the check fails. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-smoke-macos.sh        # exit 0 = the value ends in "abc"
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-smoke-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-smoke-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/driver-smoke
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-smoke: cannot build $1" >&2; exit 1; }; }
build demo/bidi-caret/main.byn "$dir/bidi-caret"
driver=$(bash scripts/build-driver.sh "$dir/lawh-driver")
build driver/smoke/main.byn "$dir/smoke"
trace=$dir/trace.html
rm -f "$trace"
"$dir/smoke" "$driver" "$dir/bidi-caret" "$trace"
fail() { echo "driver-smoke: trace: $1" >&2; exit 1; }
[[ -s "$trace" ]] || fail "$trace is missing or empty"
"$bayan" run tools/driver/gen-viewer.byn -- --check >>"$log" 2>&1 || fail "the viewer template is not what gen-viewer.byn renders"
grep -q "__TRACE__" "$trace" && fail "the trace JSON is not in the viewer's slot"
grep -q '"action": *"press"' "$trace" || fail "no press step"
grep -q '"action": *"type"' "$trace" || fail "no type step"
echo "trace: $trace, $(wc -c <"$trace" | tr -d ' ') bytes"
