#!/bin/bash
# what: check the compiled default look (spec 011 T3): a fresh scripts/style-compile.sh run on
#       src/kit/ui/control/look/look.css, with styleSheet() renamed defaultLook(), gives bytes identical to
#       src/kit/ui/control/look/look-gen.byn. Writes only under tmp/ (and look-gen.byn with --update).
#       Exit 0 when fresh, 1 otherwise.
# use:  bash scripts/check-look.sh            check
#       bash scripts/check-look.sh --update   regenerate look-gen.byn
#       bash scripts/check-look.sh --goldens  redraw testdata/golden/look/*.png and tests/look-goldens-cases.test.byn: the
#                                             scenes of tests/look-scenes.test.byn and driver/look-goldens/main.byn are
#                                             staged as one script beside a link to src/kit under tmp/look-goldens/
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.5.1 or set BAYAN"; exit 1; }
want=$(sed -n "s/^ver=//p" scripts/install-bayan.sh)
have=$("$bayan" --version | awk "{print \$2}")
[ "$have" = "$want" ] || { echo "bayan $have found, $want pinned (scripts/install-bayan.sh)"; exit 1; }
export BAYAN="$bayan"

if [ "${1:-}" = "--goldens" ]; then
  stage=tmp/look-goldens
  mkdir -p "$stage" testdata/golden/look
  ln -sfn "$root/src/kit" "$stage/kit"
  cp package.byn "$stage/package.byn"
  parts="tests/look-scenes.test.byn driver/look-goldens/main.byn"
  { echo '#!/usr/bin/env bayan'; grep -h '^import ' $parts | sort -u; grep -hv '^import ' $parts; } >"$stage/gen.byn"
  "$bayan" run "$stage/gen.byn" >"$stage/run.log" 2>&1 || { grep -E '^error|-->|cannot' "$stage/run.log" | head -40; exit 1; }
  tail -1 "$stage/run.log"
  exit 0
fi

target=src/kit/ui/control/look/look-gen.byn
if grep -q 'closeOverlay(m)' driver/look/main.byn; then
  echo "driver/look/main.byn closes its menu during setup, so it never shows"
  exit 1
fi
mkdir -p tmp/look-check
log=tmp/look-check/run.log
raw=tmp/look-check/look-raw.byn
fresh=tmp/look-check/look-gen.byn
bash scripts/style-compile.sh src/kit/ui/control/look/look.css "$raw" kit.ui.control.look >"$log" 2>&1 || { grep -E '\.css|error' "$log"; exit 1; }
sed 's/^public Sheet styleSheet() uses alloc {$/public Sheet defaultLook() uses alloc {/' "$raw" >"$fresh"
grep -q '^public Sheet defaultLook() uses alloc {$' "$fresh" || { echo "compiled look has no styleSheet() to rename"; exit 1; }
if [ "${1:-}" = "--update" ]; then
  cp "$fresh" "$target"
  echo "regenerated $target"
  exit 0
fi
cmp -s "$fresh" "$target" || {
  echo "$target is stale: run bash scripts/check-look.sh --update and commit it"
  exit 1
}
echo "compiled look: fresh run identical"
