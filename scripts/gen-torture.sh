#!/bin/bash
# what: run tools/torture/gen-corpus.byn (spec 008 T9): the torture corpus under testdata/torture/corpus/, its geometry
#       goldens under testdata/torture/golden/, and tests/torture-corpus-cases.test.byn and
#       tests/torture-goldens-cases.test.byn. The script imports kit.ui.testkit, and Bayān scripts find modules only next
#       to the entry file, so this stages it beside a link to src/kit under tmp/torture-tool/ (as scripts/gen-goldens.sh
#       does) and runs it from the repository root.
#       --check writes a fresh run under tmp/torture-check/ and compares every file with the committed one; exit 1 on
#       any difference.
# use:  bash scripts/gen-torture.sh [--corpus <dir>] [--golden <dir>] [--tests <dir>]
#       bash scripts/gen-torture.sh --check
# cost: compile time of a cold `bayan test` (008 plan step 9), before and after the torture tests and cases files:
#       build 37.19s -> 37.72s real (+0.53s); test run 3.36s -> 3.63s. Gate rerun: 8.41s -> 8.42s real,
#       13.59s -> 15.40s user (+1.81s).
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.5.1 or set BAYAN"; exit 1; }
stage=tmp/torture-tool
mkdir -p "$stage"
ln -sfn "$root/src/kit" "$stage/kit"
cp tools/torture/gen-corpus.byn "$stage/gen-corpus.byn"
if [ "${1:-}" != "--check" ]; then
  exec "$bayan" run "$stage/gen-corpus.byn" -- "$@"
fi
fresh=tmp/torture-check
rm -rf "$fresh"
mkdir -p "$fresh/tests"
"$bayan" run "$stage/gen-corpus.byn" -- --corpus "$fresh/corpus" --golden "$fresh/golden" --tests "$fresh/tests" >/dev/null
status=0
diff -r "$fresh/corpus" testdata/torture/corpus >/dev/null || { echo "gen-torture: testdata/torture/corpus differs from a fresh run"; status=1; }
diff -r "$fresh/golden" testdata/torture/golden >/dev/null || { echo "gen-torture: testdata/torture/golden differs from a fresh run"; status=1; }
for f in torture-corpus-cases.test.byn torture-goldens-cases.test.byn; do
  cmp -s "$fresh/tests/$f" "tests/$f" || { echo "gen-torture: tests/$f differs from a fresh run"; status=1; }
done
[ "$status" -eq 0 ] && echo "gen-torture: corpus, goldens and cases files equal a fresh run"
exit "$status"
