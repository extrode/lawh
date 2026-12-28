#!/bin/bash
# what: check the generated localization data (spec 012, R2, R3, R4, R12; spec 020, R82, R83, R85): the vendored CLDR files match
#       SHA256SUMS, and a fresh run of tools/l10n/gen-cldr.byn gives cldr-gen.byn, region-gen.byn and words-gen.byn in
#       src/kit/locale/ byte for byte; the same for the vendored ICU file (spec 020, R85a), gen-umm-al-qura.byn and
#       umm-al-qura-gen.byn.
#       Writes only under tmp/. Exit 0 when all hold, 1 otherwise.
#       Then the catalogs (R5, R6): tools/l10n/compile.byn --check per package fails a stale generated l10n-gen.byn
#       and any R6 error.
# use:  bash scripts/l10n-check.sh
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

cldr=testdata/cldr/49.0.0
icu=testdata/icu/79.1
sha=sha256sum
command -v sha256sum >/dev/null || sha="shasum -a 256"
for d in "$cldr" "$icu"; do
  (cd "$d" && $sha -c --quiet SHA256SUMS) || { echo "$d/SHA256SUMS: mismatch"; status=1; }
done

fresh=tmp/l10n-check
mkdir -p "$fresh"
"$bayan" run tools/l10n/gen-cldr.byn -- "$cldr" "$fresh" >/dev/null
"$bayan" run tools/l10n/gen-umm-al-qura.byn -- "$icu" "$fresh" >/dev/null
for f in cldr-gen.byn region-gen.byn words-gen.byn umm-al-qura-gen.byn; do
  cmp -s "$fresh/$f" "src/kit/locale/$f" || { echo "src/kit/locale/$f differs from a fresh run"; status=1; }
done

# One compile --check per package. Today only the kit; an app package gets its own line here (its catalogs, its
# l10n-gen.byn, --use for its sources, --library/--prefix for the overrides).
overlays=()
for f in src/kit/locales/*.ftl; do
  [ "$f" = src/kit/locales/en.ftl ] || overlays+=(--overlay "$f")
done
"$bayan" run tools/l10n/compile.byn -- --source src/kit/locales/en.ftl --out src/kit/l10n-gen.byn --space kit --localizations src/kit/localizations.txt --check ${overlays[@]+"${overlays[@]}"} >"$fresh/compile.log" 2>&1 || { cat "$fresh/compile.log"; status=1; }

# The controls gallery demo (docs/plans/2026-12-13-008-controls-gallery.md), an app package: Text.message, no --space.
g=src/demos/gallery
"$bayan" run tools/l10n/compile.byn -- --source $g/locales/en.ftl --overlay $g/locales/ar.ftl --out $g/l10n-gen.byn --localizations $g/localizations.txt --use $g/gallery.byn --use demo/gallery/main.byn --check >"$fresh/compile-gallery.log" 2>&1 || { cat "$fresh/compile-gallery.log"; status=1; }
bash scripts/version-check.sh || status=1

[ $status -eq 0 ] && echo "generated files: fresh run identical, sums match, catalogs compile"
exit $status
