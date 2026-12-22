#!/bin/bash
# what: download the Unicode 18.0.0 data files kit.ui.text needs into testdata/unicode/18.0.0/ and write SHA256SUMS
#       there (spec 002, R7). Run once to vendor them; commit the files and SHA256SUMS. Needs www.unicode.org.
# A cloud session's egress proxy refuses unicode.org (403 "no rule or network setting allows this host"):
# vendor from a machine that reaches it.
# use:  bash scripts/fetch-unicode.sh [words|decomposition|linebreak]    then  bayan run tools/unicode/gen-graphemes.byn
set -euo pipefail
ver=18.0.0
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$root/testdata/unicode/$ver
files="auxiliary/GraphemeBreakProperty.txt auxiliary/GraphemeBreakTest.txt emoji/emoji-data.txt EastAsianWidth.txt DerivedCoreProperties.txt"
sums=SHA256SUMS
# `words`: only the UAX #29 word-break data (spec 006, R5), into SHA256SUMS-words.
if [ "${1:-}" = words ]; then
  files="auxiliary/WordBreakProperty.txt auxiliary/WordBreakTest.txt"
  sums=SHA256SUMS-words
fi
# `decomposition`: UnicodeData.txt for canonical decomposition (spec 006, deleteBackwardByDecomposing…).
if [ "${1:-}" = decomposition ]; then
  files="UnicodeData.txt"
  sums=SHA256SUMS-decomposition
fi
# `linebreak`: the UAX #14 data (spec 008, T2), into SHA256SUMS-linebreak.
if [ "${1:-}" = linebreak ]; then
  files="LineBreak.txt auxiliary/LineBreakTest.txt"
  sums=SHA256SUMS-linebreak
fi
for f in $files; do
  mkdir -p "$dir/$(dirname "$f")"
  curl -fsSL -o "$dir/$f" "https://www.unicode.org/Public/$ver/ucd/$f"
done
(cd "$dir" && sha256sum $files > "$sums")
cat "$dir/$sums"
