#!/bin/bash
# what: build each caller-error program in tools/panics/ to tmp/panics/ and run it; each must exit non-zero with its
#       expected panic message on stderr. Bayān 0.4.4 cannot assert a panic inside `bayan test`, so a caller error
#       that kit.ui reports with a panic is checked here. Writes only under tmp/. Exit 0 when every panic is reported.
# use:  bash scripts/check-panics.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] || { echo "check-panics: no bayan; set BAYAN" >&2; exit 1; }
mkdir -p tmp/panics

# <program in tools/panics/>|<text its panic must contain>
cases=(
  "bidi-line-reversed|panic: BidiParagraph.line: from 5 is after until 3"
  "view-wrong-end|the innermost open one is"
)

failed=0
for c in "${cases[@]}"; do
  name=${c%%|*}
  want=${c#*|}
  bin=tmp/panics/$name
  # A folder is one module, so a second program has a folder of its own.
  source=tools/panics/$name.byn; [ -f "$source" ] || source=tools/panics/$name/main.byn
  "$bayan" build "$source" -o "$bin" >"tmp/panics/$name.build.log" 2>&1 \
    || { cat "tmp/panics/$name.build.log" >&2; exit 1; }
  # Run in a command substitution so bash's own "Aborted" line goes to /dev/null, not the output.
  status=$( { "$bin" >"tmp/panics/$name.out" 2>"tmp/panics/$name.err"; echo $?; } 2>/dev/null )
  if [ "$status" -eq 0 ]; then
    echo "check-panics: $name exited 0; no panic" >&2
    failed=1
  elif ! grep -qF "$want" "tmp/panics/$name.err"; then
    echo "check-panics: $name exited $status without \"$want\" on stderr:" >&2
    cat "tmp/panics/$name.err" >&2
    failed=1
  else
    echo "check-panics: $name panics: $want"
  fi
done
exit "$failed"
