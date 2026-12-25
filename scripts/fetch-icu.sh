#!/bin/bash
# what: download ICU 79.1's islamcal.cpp, which holds the Umm al-Qura month lengths (spec 020 R64, R85a), and ICU's
#       LICENSE into testdata/icu/79.1/, and write SHA256SUMS there. Run once to vendor them; commit all three. Needs
#       raw.githubusercontent.com (unicode-org/icu).
# use:  bash scripts/fetch-icu.sh    then  bayan run tools/l10n/gen-umm-al-qura.byn (see its header)
set -euo pipefail
ver=79.1
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$root/testdata/icu/$ver
base=https://raw.githubusercontent.com/unicode-org/icu/release-$ver
mkdir -p "$dir"
curl -fsSL -o "$dir/islamcal.cpp" "$base/icu4c/source/i18n/islamcal.cpp"
curl -fsSL -o "$dir/LICENSE" "$base/LICENSE"
sha=sha256sum
command -v sha256sum >/dev/null || sha="shasum -a 256"
(cd "$dir" && $sha islamcal.cpp LICENSE > SHA256SUMS)
cat "$dir/SHA256SUMS"
