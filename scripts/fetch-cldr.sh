#!/bin/bash
# what: download the CLDR 49.0.0 JSON files kit.locale needs (plural and ordinal rules, parent locales, likely
#       subtags; spec 012 R2-R4) into testdata/cldr/49.0.0/ and write SHA256SUMS there. Run once to vendor them;
#       commit the files and SHA256SUMS. Needs raw.githubusercontent.com (unicode-org/cldr-json).
# use:  bash scripts/fetch-cldr.sh    then  bayan run tools/l10n/gen-cldr.byn
set -euo pipefail
ver=49.0.0
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$root/testdata/cldr/$ver
files="plurals.json ordinals.json parentLocales.json likelySubtags.json"
mkdir -p "$dir"
for f in $files; do
  curl -fsSL -o "$dir/$f" "https://raw.githubusercontent.com/unicode-org/cldr-json/$ver/cldr-json/cldr-core/supplemental/$f"
done
sha=sha256sum
command -v sha256sum >/dev/null || sha="shasum -a 256"
(cd "$dir" && $sha $files > SHA256SUMS)
cat "$dir/SHA256SUMS"
