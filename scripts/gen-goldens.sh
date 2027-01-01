#!/bin/bash
# what: run tools/golden/gen-goldens.byn (spec 003 R21). Bayān 0.4.4 scripts find modules only next to the entry
#       file and packages have no path dependencies, so this stages the script beside a link to src/kit under
#       tmp/golden-tool/, builds it there and runs it from the repository root. Writes testdata/golden/render/*.png (render) or
#       tests/render-goldens-cases.test.byn (embed), or the paths given.
# use:  bash scripts/gen-goldens.sh render [names…]
#       bash scripts/gen-goldens.sh embed [<goldens dir> <cases file>]
#       bash scripts/gen-goldens.sh ui [names…]     the headless UI goldens, testdata/golden/ui/*.png
#       bash scripts/gen-goldens.sh ui-embed [<goldens dir> <cases file>]
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.5.6 or set BAYAN"; exit 1; }
stage=tmp/golden-tool
mkdir -p "$stage"
ln -sfn "$root/src/kit" "$stage/kit"
ln -sfn "$root/src/demos" "$stage/demos"
cp tools/golden/gen-goldens.byn "$stage/gen-goldens.byn"
rm -f tmp/golden-tool/gen-goldens
"$bayan" build "$stage/gen-goldens.byn" -o "$stage/gen-goldens"
exec "$stage/gen-goldens" "$@"
