#!/bin/bash
# what: check the render goldens (spec 003 R20, R21, R25; laws L-e, L-f): a fresh `embed` of tests/golden/render/
#       equals the committed tests/render-goldens-cases.test.byn; the goldens folder is at most 4 MB; every golden
#       name is kebab-case .png; src/kit/ui/raster/ imports nothing from Lawh but kit.ui.render. Writes only under
#       tmp/. Exit 0 when all hold, 1 otherwise.
# use:  bash scripts/check-goldens.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
status=0

fresh=tmp/golden-check
mkdir -p "$fresh"
bash scripts/gen-goldens.sh embed tests/golden/render "$fresh/render-goldens-cases.test.byn" >/dev/null 2>&1 \
  || { echo "embed failed"; status=1; }
cmp -s "$fresh/render-goldens-cases.test.byn" tests/render-goldens-cases.test.byn \
  || { echo "tests/render-goldens-cases.test.byn differs from a fresh embed"; status=1; }

bytes=$(cat tests/golden/render/* | wc -c | tr -d ' ')
[ "$bytes" -le 4194304 ] || { echo "tests/golden/render/ is $bytes bytes, over 4 MB"; status=1; }
for f in tests/golden/render/*; do
  [[ "$(basename "$f")" =~ ^[a-z0-9]+(-[a-z0-9]+)*\.png$ ]] || { echo "$f: not a kebab-case .png"; status=1; }
done

bad=$(grep -hE '^import ' src/kit/ui/raster/*.byn | grep -vE '^import (kit\.ui\.render|core(\..*)?|std(\..*)?)$' || true)
[ -z "$bad" ] || { echo "src/kit/ui/raster imports more than kit.ui.render: $bad"; status=1; }

[ $status -eq 0 ] && echo "goldens ok"
exit $status
