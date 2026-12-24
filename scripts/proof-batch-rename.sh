#!/usr/bin/env bash
# what: the batch rename panel of the proof gate (spec 019) as it is in Dalil today, on the app API (L1), and as markup
#       would lower (examples/proof-batch-rename-{today,l1,l2}): one key script, one log for all three.
# use:  bash scripts/proof-batch-rename.sh [today|l1|l2 …]          diffs each log with testdata/demo/proof-batch-rename.txt
#       bash scripts/proof-batch-rename.sh --count [l1|l2 …]        allocations, `fast` build (scripts/alloc-count.sh)
#       BAYAN=<compiler> picks the compiler; DEBUG=1 builds in debug mode; BUILT=1 runs what was built before.
set -euo pipefail
cd "$(dirname "$0")/.."
bayan=${BAYAN:-}
[ -n "$bayan" ] || bayan=$(bash scripts/install-bayan.sh)
out=tmp/proof
mkdir -p "$out"
mode=safe
[ -z "${DEBUG:-}" ] || mode=debug
count=
if [ "${1:-}" = --count ]; then
  count=1 mode=fast
  shift
fi
[ $# -gt 0 ] || { [ -n "$count" ] && set -- l1 l2 || set -- today l1 l2; }
keys=$(grep -v '^#' testdata/demo/proof-batch-rename-keys.txt | paste -sd, -)
for v in "$@"; do
  bin=$out/$v-$mode
  [ -n "${BUILT:-}" ] || "$bayan" build --mode "$mode" "examples/proof-batch-rename-$v/src/app" -o "$bin" >"$out/$v.log" 2>&1 \
    || { grep -A8 '^error' "$out/$v.log" >&2; exit 1; }
  if [ -n "$count" ]; then
    echo "$v"
    bash scripts/alloc-count.sh "$bin" --count
    continue
  fi
  { "$bin" --fake-host "$keys"; echo "== fifteen files"; "$bin" --fake-host "shift-cmd-b,resize:800x641,text:49,escape" --many; } >"$out/$v.txt"
  if diff -u testdata/demo/proof-batch-rename.txt "$out/$v.txt" >"$out/$v.diff"; then
    echo "proof-batch-rename: $v matches testdata/demo/proof-batch-rename.txt"
  else
    head -40 "$out/$v.diff" >&2
    echo "proof-batch-rename: $v differs: $out/$v.diff" >&2
    exit 1
  fi
done
