#!/usr/bin/env bash
# what: the proof gate on Midad's find in files (spec 019, benchmarks/2026-12-24-app-api-proof-midad.md): builds the screen as it is
#       today, on L1 and as L2 would lower, runs the keys of testdata/demo/proof-find-keys.txt through each on the fake platform and
#       diffs what happened, what the window shows and a hash of each picture with testdata/demo/proof-find.txt; prints the line
#       counts. Writes only under tmp/proof/.
# use:  bash scripts/proof-find.sh            the three logs and the lines
#       bash scripts/proof-find.sh --alloc    also the heap allocations of 1,000 keystrokes and 1,000 idle frames, `fast` builds, macOS
#       bash scripts/proof-find.sh --sheet    compile examples/proof-find-shared/find.css to its sheet-gen.byn, nothing else
set -euo pipefail
cd "$(dirname "$0")/.."
bayan=${BAYAN:-}
[ -n "$bayan" ] || bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
[ -n "$bayan" ] || { echo "proof-find: no bayan; set BAYAN" >&2; exit 1; }
if [ "${1:-}" = --sheet ]; then
  out=$PWD/examples/proof-find-shared/sheet-gen.byn
  BAYAN=$bayan bash scripts/style-compile.sh "$PWD/examples/proof-find-shared/find.css" "$out" proof-sheet
  sed 's/^import kit\./import lawh.kit./' "$out" > "$out.new" && mv "$out.new" "$out"
  exit 0
fi
mkdir -p tmp/proof
build() {  # <example> <binary> [flags…]
  local ex=$1 bin=$2; shift 2
  "$bayan" build "$@" "examples/$ex/main.byn" -o "tmp/proof/$bin" > "tmp/proof/$bin.log" 2>&1 || { cat "tmp/proof/$bin.log" >&2; exit 1; }
}
keys=$(paste -sd, testdata/demo/proof-find-keys.txt)
for x in today l1 lowered; do
  build "proof-find-$x" "$x"
  "tmp/proof/$x" "$keys" > "tmp/proof/$x.txt"
  diff -u testdata/demo/proof-find.txt "tmp/proof/$x.txt" > "tmp/proof/$x.diff" \
    || { head -40 "tmp/proof/$x.diff" >&2; echo "proof-find: $x differs from testdata/demo/proof-find.txt" >&2; exit 1; }
  echo "proof-find: $x matches testdata/demo/proof-find.txt"
done
bash scripts/proof-lines.sh examples/proof-find-l1/find-panel.byn examples/proof-find-l2/find-panel.l2.txt \
  examples/proof-find-today/folder-find.byn examples/proof-find-shared/model.byn
if [ "${1:-}" = --alloc ]; then
  for x in l1 lowered; do
    build "proof-find-$x" "$x-fast" --mode fast
    echo "$x: $(bash scripts/alloc-count.sh "tmp/proof/$x-fast" --count | paste -sd, -)"
  done
fi
