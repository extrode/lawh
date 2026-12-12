#!/bin/bash
# what: download the CLDR 49.0.0 JSON files kit.locale needs (plural and ordinal rules, parent locales, likely
#       subtags; spec 012 R2-R4; and per-locale formats for en, de, ar, T7) into testdata/cldr/49.0.0/ and write SHA256SUMS there. Run once to vendor them;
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
# Per-locale formats (T7): dates, relative-time fields, numbers, currencies, units and list patterns for en, de, ar.
main=""
for loc in en de ar; do
  for pkg in cldr-dates-full:ca-gregorian cldr-dates-full:dateFields cldr-numbers-full:numbers cldr-numbers-full:currencies cldr-units-full:units cldr-misc-full:listPatterns; do
    f=main/$loc/${pkg#*:}.json
    mkdir -p "$dir/main/$loc"
    curl -fsSL -o "$dir/$f" "https://raw.githubusercontent.com/unicode-org/cldr-json/$ver/cldr-json/${pkg%%:*}/$f"
    main="$main $f"
  done
done
(cd "$dir" && $sha $files $main > SHA256SUMS)
cat "$dir/SHA256SUMS"
