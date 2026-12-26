# ICU source with calendar data

`79.1/islamcal.cpp`: ICU4C's Islamic calendars, as the tag `release-79.1` of `https://github.com/unicode-org/icu` has the
file at `icu4c/source/i18n/islamcal.cpp`, fetched by `scripts/fetch-icu.sh` on 2026-12-26 for spec 020. Only its table
`UMALQURA_MONTHLENGTH` is used: the lengths of the months of the Umm al-Qura calendar, 1300 to 1600 AH. It is read as text
and never compiled.

License: Unicode License V3 (SPDX `Unicode-3.0`), in `79.1/LICENSE`; the notice must go with copies of the data.
SHA-256: see `79.1/SHA256SUMS`. `tools/l10n/gen-umm-al-qura.byn` turns it into `src/kit/locale/umm-al-qura-gen.byn`;
`scripts/l10n-check.sh` checks that that is fresh.
