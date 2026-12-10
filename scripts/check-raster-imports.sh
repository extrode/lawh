#!/usr/bin/env bash
# what: Proof of law L005: no module under src/kit/ui/raster/ imports anything outside the display-list whitelist
# (kit.ui.render, kit.core, the standard library). Prints each offending import and exits 1.
set -euo pipefail
cd "$(dirname "$0")/.."
bad=$(grep -HnE '^[[:space:]]*import[[:space:]]' src/kit/ui/raster/*.byn \
  | grep -vE 'import[[:space:]]+(kit\.ui\.render|kit\.core(\.[a-z.]+)?|std(\.[a-z.]+)?)[[:space:]]*$' || true)
if [ -n "$bad" ]; then
  echo "L005 counterexample: raster imports outside the whitelist:" >&2
  echo "$bad" >&2
  exit 1
fi
n=$(grep -hcE '^[[:space:]]*import[[:space:]]' src/kit/ui/raster/*.byn | paste -sd+ - | bc)
echo "L005 holds: $n raster import(s), all in the whitelist"
