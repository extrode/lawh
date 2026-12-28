# Unicode CLDR data

`49.0.0/`: JSON files of Unicode CLDR 49.0.0, as the tag `49.0.0` of `https://github.com/unicode-org/cldr-json` has
them, fetched by `scripts/fetch-cldr.sh` (the first files for spec 012; week, clock, calendar and digit data, the
Umm al-Qura calendar names and `en-GB`, `ar-SA`, `ar-EG` and `he` on 2026-12-25 for spec 020). Files keep their names;
`main/<locale>/` holds one locale each.

`defaultNumberingSystems.json` is not a CLDR file: the script makes it from the `defaultNumberingSystem` of every
locale's `numbers.json` in the npm package `cldr-numbers-full` 49.0.0.

License: Unicode License V3 (SPDX `Unicode-3.0`), in `49.0.0/LICENSE`; the notice must go with copies of the data.
SHA-256: see `49.0.0/SHA256SUMS`. `tools/l10n/gen-cldr.byn` turns them into `src/kit/locale/cldr-gen.byn`, `region-gen.byn`
and `words-gen.byn`; `scripts/l10n-check.sh` checks that those are fresh.
