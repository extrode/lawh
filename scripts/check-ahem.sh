#!/bin/bash
# what: spec 008 T4. testdata/fonts/ahem/Ahem.ttf matches its SHA256SUMS, and a fresh run of tools/fonts/gen-ahem.byn
#       writes src/kit/ui/testkit/ahem-tables.byn byte for byte. Exit 0 when both hold.
# use:  bash scripts/check-ahem.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-bayan}
(cd testdata/fonts/ahem && shasum -a 256 -c --quiet SHA256SUMS) || { echo "check-ahem: Ahem.ttf does not match SHA256SUMS" >&2; exit 1; }
fresh=tmp/ahem-check
mkdir -p "$fresh"
"$bayan" run tools/fonts/gen-ahem.byn -- --out "$fresh" >/dev/null
cmp -s "$fresh/ahem-tables.byn" src/kit/ui/testkit/ahem-tables.byn || { echo "check-ahem: ahem-tables.byn is stale; rerun tools/fonts/gen-ahem.byn" >&2; exit 1; }
echo "check-ahem: ok"
