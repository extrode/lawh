#!/bin/bash
# what: download the Unicode 18.0.0 data files kit.ui.text needs into testdata/unicode/18.0.0/ and write SHA256SUMS
#       there (spec 002, R7). Run once to vendor them; commit the files and SHA256SUMS. Needs www.unicode.org.
# use:  bash scripts/fetch-unicode.sh            then  bayan run tools/unicode/gen-graphemes.byn
set -euo pipefail
ver=18.0.0
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$root/testdata/unicode/$ver
files="auxiliary/GraphemeBreakProperty.txt auxiliary/GraphemeBreakTest.txt emoji/emoji-data.txt EastAsianWidth.txt DerivedCoreProperties.txt"
for f in $files; do
  mkdir -p "$dir/$(dirname "$f")"
  curl -fsSL -o "$dir/$f" "https://www.unicode.org/Public/$ver/ucd/$f"
done
(cd "$dir" && sha256sum $files > SHA256SUMS)
cat "$dir/SHA256SUMS"
