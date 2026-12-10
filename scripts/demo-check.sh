#!/bin/bash
# what: build the BiDi caret demo (demo/bidi-caret/main.byn) to tmp/demo/bidi-caret and run its event loop on the
#       fake platform (no window; one glyph per character, advance 10) with the keys end, right (held at the last
#       slot), home, left (held at 0), right 20 times (across both direction changes) and left 20 times back to 0.
#       The calls it makes (shape, fill, draw, present; the info line names slot and byte) are diffed with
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
list=$(IFS=,; echo "${keys[*]}")
"$bin" --fake-host "$list" > "$out"
frames=$(grep -c '^present$' "$out" || true)
[ "$frames" -eq $((${#keys[@]} + 1)) ] || { echo "demo-check: $frames frames for ${#keys[@]} keys and a resize" >&2; exit 1; }

# ⌘← and ⌘→ (row-left, row-right) land where Home and End do on this one-line demo.
for pair in "end,row-left|end,home" "home,row-right|home,end"; do
  [ "$("$bin" --fake-host "${pair%%|*}" 2>&1)" = "$("$bin" --fake-host "${pair#*|}" 2>&1)" ] \
    || { echo "demo-check: keys ${pair%%|*} differ from ${pair#*|}" >&2; exit 1; }
done

if diff -u testdata/demo/caret-walk.txt "$out"; then
  echo "demo-check: ${#keys[@]} keys, $frames frames match testdata/demo/caret-walk.txt"
else
  echo "demo-check: output differs from testdata/demo/caret-walk.txt" >&2
  exit 1
fi
