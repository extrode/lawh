#!/bin/bash
# what: check kit.ui.text's generated files (spec 002, R7, R8): the vendored Unicode files match SHA256SUMS, a fresh
#       run of tools/unicode/gen-graphemes.byn gives byte-identical tables and test data, and the module imports only
#       std (and core, which needs no import). Writes only under tmp/. Exit 0 when all hold, 1 otherwise.
# use:  bash scripts/check-unicode-tables.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
# The pinned release when install-bayan.sh has a build for this host (Linux x64); otherwise $BAYAN or the bayan on
# PATH (macOS, Windows, Linux arm64). Either way it must be the pinned version.
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  if [ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ]; then
    bayan=$(bash scripts/install-bayan.sh)
  else
    bayan=$(command -v bayan || true)
  fi
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.4.4 or set BAYAN"; exit 1; }
want=$(sed -n "s/^ver=//p" scripts/install-bayan.sh)
have=$("$bayan" --version | awk "{print \$2}")
[ "$have" = "$want" ] || { echo "bayan $have found, $want pinned (scripts/install-bayan.sh)"; exit 1; }
status=0

sha=sha256sum
command -v sha256sum >/dev/null || sha="shasum -a 256"
(cd testdata/unicode/18.0.0 && $sha -c --quiet SHA256SUMS) || { echo "SHA256SUMS: mismatch"; status=1; }

fresh=tmp/unicode-check
mkdir -p "$fresh/out" "$fresh/tests"
"$bayan" run tools/unicode/gen-graphemes.byn -- --out "$fresh/out" --tests "$fresh/tests" >/dev/null
for f in grapheme-tables.byn width-tables.byn; do
  cmp -s "$fresh/out/$f" "src/kit/ui/text/$f" || { echo "src/kit/ui/text/$f differs from a fresh run"; status=1; }
done
for f in grapheme-break-cases.test.byn width-golden.test.byn; do
  cmp -s "$fresh/tests/$f" "tests/$f" || { echo "tests/$f differs from a fresh run"; status=1; }
done

bad=$(grep -hE '^[[:space:]]*import[[:space:]]' src/kit/ui/text/*.byn | grep -vE '^[[:space:]]*import[[:space:]]+(std|core)(\.|[[:space:]]|$)' || true)
[ -z "$bad" ] || { echo "kit.ui.text imports more than core and std:"; echo "$bad"; status=1; }

[ $status -eq 0 ] && echo "unicode tables: fresh run identical, imports core/std only"
exit $status
