#!/bin/bash
# what: build the BiDi caret demo (demo/bidi-caret/main.byn) to tmp/demo/bidi-caret and walk its caret from slot 0:
#       end, right (held at the last slot), home, left (held at 0), right 20 times (across both direction changes), left 20 times back to 0, each run starting from
#       the slot the last one printed. The outputs, each after a `> --slot <k> --key <key>` line, are diffed with
#       testdata/demo/caret-walk.txt. Writes only under tmp/. Exit 0 on a match, 1 otherwise.
# use:  bash scripts/demo-check.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] || { echo "demo-check: no bayan; set BAYAN" >&2; exit 1; }
mkdir -p tmp/demo
bin=tmp/demo/bidi-caret
"$bayan" build demo/bidi-caret/main.byn -o "$bin" >tmp/demo/build.log 2>&1 || { cat tmp/demo/build.log >&2; exit 1; }

keys=(end right home left)
for _ in $(seq 20); do keys+=(right); done
for _ in $(seq 20); do keys+=(left); done

out=tmp/demo/caret-walk.txt
: > "$out"
slot=0
for key in "${keys[@]}"; do
  echo "> --slot $slot --key $key" >> "$out"
  "$bin" --slot "$slot" --key "$key" > tmp/demo/step.txt
  cat tmp/demo/step.txt >> "$out"
  slot=$(awk '$1 == "caret" { print $2 }' tmp/demo/step.txt)
  [ -n "$slot" ] || { echo "demo-check: no caret line after --key $key (output in tmp/demo/step.txt)" >&2; exit 1; }
done

if diff -u testdata/demo/caret-walk.txt "$out"; then
  echo "demo-check: ${#keys[@]} steps match testdata/demo/caret-walk.txt"
else
  echo "demo-check: output differs from testdata/demo/caret-walk.txt" >&2
  exit 1
fi
