#!/bin/bash
# what: download the CLDR 49.0.0 JSON files kit.locale needs into testdata/cldr/49.0.0/ and write SHA256SUMS there:
#       plural and ordinal rules, parent locales, likely subtags (spec 012 R2-R4); week, clock, calendar and digit data
#       (spec 020 R82, R85); per-locale dates, numbers and lists for en, en-GB, de, ar, ar-SA, ar-EG, he (012 T7, 020 R83).
#       Run once to vendor them; commit the files and SHA256SUMS. Needs raw.githubusercontent.com
#       (unicode-org/cldr-json), registry.npmjs.org and python3.
# use:  bash scripts/fetch-cldr.sh    then  bayan run tools/l10n/gen-cldr.byn
set -euo pipefail
ver=49.0.0
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$root/testdata/cldr/$ver
base=https://raw.githubusercontent.com/unicode-org/cldr-json/$ver
files="plurals.json ordinals.json parentLocales.json likelySubtags.json weekData.json timeData.json calendarPreferenceData.json numberingSystems.json"
mkdir -p "$dir"
for f in $files; do
  curl -fsSL -o "$dir/$f" "$base/cldr-json/cldr-core/supplemental/$f"
done
curl -fsSL -o "$dir/LICENSE" "$base/LICENSE"
sha=sha256sum
command -v sha256sum >/dev/null || sha="shasum -a 256"

# defaultNumberingSystems.json: which digits each locale uses. CLDR has that only in each locale's own numbers.json, so
# this one file is made here from all 657 of the same release's npm package; only the one key is read from each.
work=$(mktemp -d "${TMPDIR:-/tmp}/cldr.XXXXXX")
trap 'rm -rf "$work"' EXIT
curl -fsSL -o "$work/numbers.tgz" "https://registry.npmjs.org/cldr-numbers-full/-/cldr-numbers-full-$ver.tgz"
echo "753da9481ac5c0d0566a23ab89c3945d7e4cb1dae6f6d5a87c0329a8640e7593  $work/numbers.tgz" | $sha -c --quiet -
python3 -I -c '
import json, sys, tarfile
found = {}
with tarfile.open(sys.argv[1]) as t:
    for m in t:
        parts = m.name.split("/")
        if m.isfile() and len(parts) == 4 and parts[1] == "main" and parts[3] == "numbers.json":
            numbers = json.load(t.extractfile(m))["main"][parts[2]]["numbers"]
            found[parts[2]] = numbers["defaultNumberingSystem"]
with open(sys.argv[2], "w", encoding="utf-8", newline="\n") as out:
    json.dump({"supplemental": {"defaultNumberingSystems": dict(sorted(found.items()))}}, out, indent=2)
    out.write("\n")
' "$work/numbers.tgz" "$dir/defaultNumberingSystems.json"

# Per-locale formats: dates (Gregorian and Umm al-Qura), relative-time fields, numbers, currencies, units and list
# patterns.
main=""
for loc in en en-GB de ar ar-SA ar-EG he; do
  for pkg in cldr-dates-full:ca-gregorian cldr-cal-islamic-full:ca-islamic-umalqura cldr-dates-full:dateFields cldr-numbers-full:numbers cldr-numbers-full:currencies cldr-units-full:units cldr-misc-full:listPatterns; do
    f=main/$loc/${pkg#*:}.json
    mkdir -p "$dir/main/$loc"
    curl -fsSL -o "$dir/$f" "$base/cldr-json/${pkg%%:*}/$f"
    main="$main $f"
  done
done
(cd "$dir" && $sha $files defaultNumberingSystems.json LICENSE $main > SHA256SUMS)
cat "$dir/SHA256SUMS"
