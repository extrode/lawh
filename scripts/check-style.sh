#!/bin/bash
# what: check the generated style code (spec 005 R6, R12a, A8): a fresh run of tools/style/gen-properties.byn gives
#       bytes identical to src/kit/ui/style/properties-gen.byn. Bayān 0.4.4 scripts find modules only next to the entry
#       file, so the tool is staged beside a link to src/kit under tmp/style-tool/. Writes only under tmp/ (and the
#       generated file with --update). Exit 0 when fresh, 1 otherwise.
# use:  bash scripts/check-style.sh            check
#       bash scripts/check-style.sh --update   regenerate src/kit/ui/style/properties-gen.byn
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.4.4 or set BAYAN"; exit 1; }
want=$(sed -n "s/^ver=//p" scripts/install-bayan.sh)
have=$("$bayan" --version | awk "{print \$2}")
[ "$have" = "$want" ] || { echo "bayan $have found, $want pinned (scripts/install-bayan.sh)"; exit 1; }

stage=tmp/style-tool
mkdir -p "$stage"
ln -sfn "$root/src/kit" "$stage/kit"
cp tools/style/gen-properties.byn "$stage/gen-properties.byn"
mkdir -p tmp/style-check
log=tmp/style-check/run.log
generate() {
  "$bayan" run "$stage/gen-properties.byn" -- "$1" >"$log" 2>&1 || { cat "$log"; exit 1; }
}
if [ "${1:-}" = "--update" ]; then
  generate src/kit/ui/style/properties-gen.byn
  echo "regenerated src/kit/ui/style/properties-gen.byn"
  exit 0
fi
fresh=tmp/style-check/properties-gen.byn
generate "$fresh"
cmp -s "$fresh" src/kit/ui/style/properties-gen.byn || {
  echo "src/kit/ui/style/properties-gen.byn is stale: run bash scripts/check-style.sh --update and commit it"
  exit 1
}
echo "generated style code: fresh run identical"
