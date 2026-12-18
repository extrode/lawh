#!/bin/bash
# what: check the generated files (spec 002, R7, R8; spec 001 R10): the vendored Unicode files match SHA256SUMS,
#       SHA256SUMS-bidi, SHA256SUMS-decomposition, SHA256SUMS-words and SHA256SUMS-linebreak, and
#       testdata/hyphenation matches its SHA256SUMS; fresh runs of tools/unicode/gen-graphemes.byn, tools/unicode/gen-words.byn, tools/unicode/gen-linebreak.byn, tools/unicode/gen-decomposition.byn, tools/unicode/gen-bidi.byn,
#       tools/hyphenation/gen-hyphenation.byn and tools/node/gen-goldens.byn give byte-identical tables and test data; kit.ui.text imports only std (and core,
#       which needs no import). Writes only under tmp/. Exit 0 when all hold, 1 otherwise.
# use:  bash scripts/check-unicode-tables.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
# $BAYAN, else the pinned release when install-bayan.sh has a build for this host (Linux, macOS), else the bayan on
# PATH (Windows). Either way it must be the pinned version.
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.5.6 or set BAYAN"; exit 1; }
want=$(sed -n "s/^ver=//p" scripts/install-bayan.sh)
have=$("$bayan" --version | awk "{print \$2}")
[ "$have" = "$want" ] || { echo "bayan $have found, $want pinned (scripts/install-bayan.sh)"; exit 1; }
status=0

sha=sha256sum
command -v sha256sum >/dev/null || sha="shasum -a 256"
for sums in SHA256SUMS SHA256SUMS-bidi SHA256SUMS-decomposition SHA256SUMS-words SHA256SUMS-linebreak; do
  (cd testdata/unicode/18.0.0 && $sha -c --quiet "$sums") || { echo "$sums: mismatch"; status=1; }
done
(cd testdata/hyphenation && $sha -c --quiet SHA256SUMS) || { echo "testdata/hyphenation/SHA256SUMS: mismatch"; status=1; }

fresh=tmp/unicode-check
mkdir -p "$fresh/out" "$fresh/tests"
"$bayan" run tools/unicode/gen-graphemes.byn -- --out "$fresh/out" --tests "$fresh/tests" >/dev/null
"$bayan" run tools/unicode/gen-words.byn -- --out "$fresh/out" --tests "$fresh/tests" >/dev/null
"$bayan" run tools/unicode/gen-linebreak.byn -- --out "$fresh/out" --tests "$fresh/tests" >/dev/null
"$bayan" run tools/unicode/gen-decomposition.byn -- --out "$fresh/out" >/dev/null
"$bayan" run tools/unicode/gen-bidi.byn -- testdata/unicode/18.0.0 "$fresh/out/bidi-tables.byn" \
  "$fresh/tests/text-bidi-conformance-cases.test.byn" >/dev/null
"$bayan" run tools/hyphenation/gen-hyphenation.byn -- --out "$fresh/out" --tests "$fresh/tests" >/dev/null
"$bayan" run tools/node/gen-goldens.byn -- testdata/node "$fresh/tests/node-goldens-cases.test.byn" >/dev/null
for f in grapheme-tables.byn width-tables.byn word-tables.byn line-break-tables.byn decomposition-tables.byn bidi-tables.byn \
  hyphenation-tables.byn; do
  cmp -s "$fresh/out/$f" "src/kit/ui/text/$f" || { echo "src/kit/ui/text/$f differs from a fresh run"; status=1; }
done
for f in text-grapheme-break-cases.test.byn text-width-golden.test.byn text-word-break-cases.test.byn \
  text-line-break-cases.test.byn text-bidi-conformance-cases.test.byn node-goldens-cases.test.byn text-hyphenation-cases.test.byn; do
  cmp -s "$fresh/tests/$f" "tests/$f" || { echo "tests/$f differs from a fresh run"; status=1; }
done

bad=$(grep -hE '^[[:space:]]*import[[:space:]]' src/kit/ui/text/*.byn | grep -vE '^[[:space:]]*import[[:space:]]+(std|core)(\.|[[:space:]]|$)' || true)
[ -z "$bad" ] || { echo "kit.ui.text imports more than core and std:"; echo "$bad"; status=1; }

[ $status -eq 0 ] && echo "generated files: fresh runs identical, sums match, kit.ui.text imports core/std only"
exit $status
