#!/bin/bash
# what: check kit.ui.text's generated files (spec 002, R7, R8): the vendored Unicode files match SHA256SUMS, a fresh
#       run of tools/unicode/gen-graphemes.byn gives byte-identical tables and test data, and the module imports only
#       std (and core, which needs no import). Writes only under tmp/. Exit 0 when all hold, 1 otherwise.
# use:  bash scripts/check-unicode-tables.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=$(bash scripts/install-bayan.sh)
status=0

(cd testdata/unicode/18.0.0 && sha256sum -c --quiet SHA256SUMS) || { echo "SHA256SUMS: mismatch"; status=1; }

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
