#!/usr/bin/env bash
# what: run a program with its heap allocations counted (spec 019, "The proof gate"); it reads the count with
#       gethostid(), as tools/alloc-count/probe.byn does. macOS only; everything it builds goes under tmp/alloc/.
# use:  bash scripts/alloc-count.sh <binary> [args…]
#       bash scripts/alloc-count.sh --check   build the probe in fast mode; fail unless an idle loop counts 0
#                                             allocations and 1,000 made texts at least 1,000, twice the same;
#                                             and unless a View refresh, a changed state or class and a pass over unchanged rows count 0
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
[ "$(uname)" = Darwin ] || { echo "alloc-count: macOS only"; exit 2; }
[ $# -ge 1 ] || { echo "use: bash scripts/alloc-count.sh <binary> [args…] | --check"; exit 2; }
out="$root/tmp/alloc"
mkdir -p "$out"
clang -O2 -Wall -dynamiclib -o "$out/count.dylib" "$root/tools/alloc-count/count.c"
if [ "$1" != --check ]; then
  DYLD_INSERT_LIBRARIES="$out/count.dylib" exec "$@"
fi
bayan=${BAYAN:-}
[ -n "$bayan" ] || bayan=$(bash "$root/scripts/install-bayan.sh" 2>/dev/null) || bayan=$(command -v bayan || true)
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "alloc-count: no bayan; set BAYAN"; exit 1; }
"$bayan" build --mode fast "$root/tools/alloc-count/probe.byn" -o "$out/probe" > "$out/build.log" 2>&1 || { cat "$out/build.log"; exit 1; }
one=$(DYLD_INSERT_LIBRARIES="$out/count.dylib" "$out/probe")
two=$(DYLD_INSERT_LIBRARIES="$out/count.dylib" "$out/probe")
echo "$one"
idle=$(sed -n 's/^idle //p' <<< "$one")
texts=$(sed -n 's/^texts //p' <<< "$one")
[ "$one" = "$two" ] || { echo "alloc-count: two runs differ: $two"; exit 1; }
[ "$idle" = 0 ] && [ "$texts" -ge 1000 ] || { echo "alloc-count: wrong counts"; exit 1; }
echo "alloc-count: the counter works"
# A refresh that changes nothing, and an event without an action, ask for no memory (spec 019 R12, R14).
"$bayan" build --mode fast "$root/tools/alloc-count/refresh/main.byn" -o "$out/refresh" > "$out/build.log" 2>&1 || { cat "$out/build.log"; exit 1; }
same=$(DYLD_INSERT_LIBRARIES="$out/count.dylib" "$out/refresh")
echo "$same"
for kind in same rows flags cells class events values drag; do
  grep -qx "$kind 0" <<< "$same" || { echo "alloc-count: $kind asks for memory"; exit 1; }
done
echo "alloc-count: a refresh asks for no memory, nor does a changed state or class"
