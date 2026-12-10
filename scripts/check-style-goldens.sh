#!/bin/bash
# what: check the style goldens (spec 005 T14, A1, A2): a fresh run of tools/style/gen-goldens.byn on testdata/style/
#       a1-* and a2-* gives bytes identical to tests/style-goldens-cases.test.byn. Bayān 0.4.4 scripts find modules
#       only next to the entry file, so the tool is staged beside a link to src/kit under tmp/style-tool/. Writes only
#       under tmp/ (and the generated file with --update). Exit 0 when fresh, 1 otherwise.
# use:  bash scripts/check-style-goldens.sh            check
#       bash scripts/check-style-goldens.sh --update   regenerate tests/style-goldens-cases.test.byn
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.5.1 or set BAYAN"; exit 1; }

stage=tmp/style-tool
mkdir -p "$stage" tmp/style-check
ln -sfn "$root/src/kit" "$stage/kit"
cp tools/style/gen-goldens.byn "$stage/gen-goldens.byn"
cp package.byn "$stage/package.byn"
files=$(cd testdata/style && LC_ALL=C find a1-* a2-* -type f | LC_ALL=C sort)
generate() {
  # shellcheck disable=SC2086
  "$bayan" run "$stage/gen-goldens.byn" -- testdata/style "$1" $files >tmp/style-check/goldens.log 2>&1 \
    || { cat tmp/style-check/goldens.log; exit 1; }
}
if [ "${1:-}" = "--update" ]; then
  generate tests/style-goldens-cases.test.byn
  echo "regenerated tests/style-goldens-cases.test.byn"
  exit 0
fi
fresh=tmp/style-check/style-goldens-cases.test.byn
generate "$fresh"
cmp -s "$fresh" tests/style-goldens-cases.test.byn || {
  echo "tests/style-goldens-cases.test.byn is stale: run bash scripts/check-style-goldens.sh --update and commit it"
  exit 1
}
echo "style goldens: fresh run identical"
