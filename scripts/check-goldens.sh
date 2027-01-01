#!/bin/bash
# what: check the render and UI goldens (spec 003 R20, R21, R25; laws L-e, L-f): a fresh `embed` of testdata/golden/render/
#       equals the committed tests/render-goldens-cases.test.byn; the goldens folder is at most 4 MB; every golden
#       name is kebab-case .png; src/kit/ui/raster/ imports nothing from Lawh but kit.ui.render.contract. And the layout
#       goldens (spec 004 R16): tools/node/gen-goldens.byn on testdata/layout/ equals the committed
#       tests/layout-goldens-cases.test.byn. Writes only under tmp/. Exit 0 when all hold, 1 otherwise.
# use:  bash scripts/check-goldens.sh
#       bash scripts/check-goldens.sh --write-layout   regenerate tests/layout-goldens-cases.test.byn, then check
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
status=0

# The layout scenes, in the order of tests/layout-goldens.test.byn; each has an LTR and an `-rtl` golden.
layout_names=()
for scene in block-nested flex-justify flex-align flex-wrap flex-column thirds positioned mixed-direction order-gap \
    flex-limits; do
  layout_names+=("$scene" "$scene-rtl")
done
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
layout_cases() {
  "$bayan" run tools/node/gen-goldens.byn -- testdata/layout "$1" layout "${layout_names[@]}" >/dev/null 2>&1
}
if [ "${1:-}" = "--write-layout" ]; then
  layout_cases tests/layout-goldens-cases.test.byn || { echo "layout embed failed"; exit 1; }
fi

fresh=tmp/golden-check
mkdir -p "$fresh"
bash scripts/gen-goldens.sh embed testdata/golden/render "$fresh/render-goldens-cases.test.byn" >/dev/null 2>&1 \
  || { echo "embed failed"; status=1; }
cmp -s "$fresh/render-goldens-cases.test.byn" tests/render-goldens-cases.test.byn \
  || { echo "tests/render-goldens-cases.test.byn differs from a fresh embed"; status=1; }
# The headless UI goldens (docs/architecture/004-ui-testing.md): the same check for testdata/golden/ui/, with
# the tool gen-goldens.sh built above.
tmp/golden-tool/gen-goldens ui-embed testdata/golden/ui "$fresh/ui-goldens-cases.test.byn" >/dev/null 2>&1 \
  || { echo "ui-embed failed"; status=1; }
cmp -s "$fresh/ui-goldens-cases.test.byn" tests/ui-goldens-cases.test.byn \
  || { echo "tests/ui-goldens-cases.test.byn differs from a fresh ui-embed"; status=1; }

bytes=$(cat testdata/golden/render/* | wc -c | tr -d ' ')
[ "$bytes" -le 4194304 ] || { echo "testdata/golden/render/ is $bytes bytes, over 4 MB"; status=1; }
for f in testdata/golden/render/*; do
  [[ "$(basename "$f")" =~ ^[a-z0-9]+(-[a-z0-9]+)*\.png$ ]] || { echo "$f: not a kebab-case .png"; status=1; }
done

bad=$(grep -hE '^import ' src/kit/ui/raster/*.byn | grep -vE '^import (kit\.ui\.render\.contract|core(\..*)?|std(\..*)?)$' || true)
[ -z "$bad" ] || { echo "src/kit/ui/raster imports more than kit.ui.render.contract: $bad"; status=1; }

layout_cases "$fresh/layout-goldens-cases.test.byn" || { echo "layout embed failed"; status=1; }
cmp -s "$fresh/layout-goldens-cases.test.byn" tests/layout-goldens-cases.test.byn \
  || { echo "tests/layout-goldens-cases.test.byn differs from a fresh embed of testdata/layout"; status=1; }
for f in testdata/layout/*; do
  [[ "$(basename "$f")" =~ ^[a-z0-9]+(-[a-z0-9]+)*\.txt$ ]] || { echo "$f: not a kebab-case .txt"; status=1; }
done

[ $status -eq 0 ] && echo "goldens ok"
exit $status
