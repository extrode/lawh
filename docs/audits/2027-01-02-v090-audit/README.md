# Lawh v0.9.0 Full Codebase Audit (2027-01-02)

Three-worker static audit of `dev` post-`v0.8.0` (`d11d429`) covering Core/IO/Render/Text/Edit, Controls/Style/CSS/Locale/Live, and Platform/Driver/Scripts/Laws, including verification of deferred `v0.8.0` P2 items.

- **Reports:** 3 chunk files in this directory
- **New findings:** `0 P0`, `1 P1`, `12 P2`, `34 P3` (**47 new**)
- **Carry-over from `v0.8.0`:** `2` held owner-decision P1s (`API-02`, `SCL-002`), `1` held P3 (`LTB-20`), `70` open P2s confirmed still present in scope.
- **Disposition (2027-01-03):** the 3 held items are decided; `1 P1` and `7 P2` of the new findings are fixed, tested, and merged into `dev`, along with the companion UI contrast fixes, headless contrast/a11y/usability test gates, and coverage batches. `N-04`, `N-05`, `PDS-03` and the P3s stay open.

## Chunk Reports

| Chunk | File | New (P0 / P1 / P2 / P3) | Open v0.8.0 P2s |
|---|---|---|---:|
| Core, IO, Layout, Render, Text, Edit | [core-io-render.md](core-io-render.md) | 0 / 1 / 3 / 11 | 20 |
| Controls, Style, CSS, Locale, Live | [controls-style-locale.md](controls-style-locale.md) | 0 / 0 / 6 / 11 | 19 |
| Platform, Driver, Scripts, Laws | [platform-driver-scripts.md](platform-driver-scripts.md) | 0 / 0 / 3 / 12 | 31 |

## Top New Findings (P1 & P2)

| ID | Sev | Location | Summary |
|---|---|---|---|
| `CIR-01` | **P1** | `src/kit/io/save-windows.byn:264-280` | Failed `ReplaceFileW` deletes the temp file, which may be the only copy left (verify Win32 `1176`/`1177` semantics) |
| `CIR-02` | P2 | `src/kit/ui/run/task.byn:167-171,284-287` | `.replace` task cancels critical jobs (decide alongside owner-held `API-02`) |
| `CIR-03` | P2 | `src/kit/ui/edit/field.byn:521-525` | Cut deletes text even when clipboard write fails |
| `CIR-04` | P2 | `src/kit/ui/run/scope.byn:147,184` | `CloseGuard` never answers a quit that arrives after a close |
| `N-01` | P2 | `src/kit/ui/style/accent.byn:188-192` | Hovered/pressed accent fills drop text contrast to 2.75–4.18 in light mode (`SCL-001` guard checks selected row only) |
| `N-02` | P2 | `src/kit/ui/control/date.byn:836-850` | Date/time field exposes stale value to assistive tech while editing a segment |
| `N-03` | P2 | `src/kit/locale/text.byn:43-55` | Argument containing `U+2069` breaks out of its BiDi isolate |
| `N-04` | P2 | `src/kit/locale/compile.byn:292-323` | l10n compiler misses unknown terms |
| `N-05` | P2 | `src/kit/locale/compile.byn:292-323` | l10n compiler misses lost spans/attributes |
| `N-06` | P2 | `src/kit/locale/formats.byn:261`, `catalog.byn:219` | Decimal `"1.0"` can format as `"1 files"` |
| `PDS-01` | P2 | `scripts/build-check.sh:80-88`, `release-check.sh:109` | 13 of 77 programs are type-checked only; `release-check.sh` never passes `--full-link`, so codegen/link failures pass release gate |
| `PDS-02` | P2 | `src/kit/platform/windows/host.byn:2360` | Windows menu rebuild that changes only enabled states is dropped; disabled command's chord can still fire after `PLA-004` |
| `PDS-03` | P2 | `tests/audit-laws-platform.test.byn:99-114,149-157` | Several Windows P1 guards check source text rather than runtime behaviour |

## Owner Decisions (settled)

| ID | Decision | Branch |
|---|---|---|
| `API-02` | `.replace` never cancels a running critical job: the newer job waits for it. Only an explicit `cancel` ends it. Settles `CIR-02` too | `fix/v090-audit-core-io` |
| `SCL-002` | Keep black text on the default macOS blue `#007AFF` (5.23:1); AppKit's white is 4.02:1, under WCAG AA | `fix/v090-audit-ui-scripts` |
| `LTB-20` | Overflowing `space-around`/`space-evenly` start at the container's start edge (CSS `safe center`), for `align-content` too | `fix/v090-audit-core-io` |

## Fix Status

| Branch | Items | Tests | Merge SHA (`dev`) |
|---|---|---|---|
| `fix/v090-audit-core-io` | `CIR-01`, `CIR-02` + `API-02`, `CIR-03`, `CIR-04`, `LTB-20` | 3905 pass | `67cec4a3` |
| `fix/v090-audit-ui-scripts` | `SCL-002` / `N-01`, `N-02`, `N-03`, `N-06`, `PDS-01`, `PDS-02` | 4315 pass | `09399d2b` |
| `fix/ui-contrast-failures` | Control contrast tokens, focus rings, high-contrast accents | 3903 pass | `7939b4b7` |
| `test/ui-contrast-and-invariants` | Headless UI contrast & color-vision test matrix (`tests/ui-contrast-matrix.test.byn`) | 3916 pass | `b4141ac2` |
| `test/ui-a11y-headless-suite` | Headless accessibility & usability matrix (`tests/usability-matrix.test.byn`) | 3933 pass | `a480a10f` |
| `test/cov-batch-v090` | Driver fault & error-path coverage (`tests/driver-faults.test.byn`) | 3958 pass | `67e2ec42` |
| `test/cov-batch-2` | CSS values & XLIFF error-path coverage (`tests/css-values-errors.test.byn`, `tests/l10n-xliff-errors.test.byn`) | 3994 pass | `3872e62c` |

## Notes
- Plus 4 `src/kit/io` edge-case observations from the coverage worker (`setuid` cleared by `fchmod` before write on macOS; 248–255 byte filenames fail temp create; >2 GB single `write` hits macOS `EINVAL`; embedded NUL truncated at C boundary).
- No source files were modified by the audit workers.
