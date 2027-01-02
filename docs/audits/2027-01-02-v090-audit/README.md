# Lawh v0.9.0 Full Codebase Audit (2027-01-02)

Three-worker static audit of `dev` post-`v0.8.0` (`d11d429`) covering Core/IO/Render/Text/Edit, Controls/Style/CSS/Locale/Live, and Platform/Driver/Scripts/Laws, including verification of deferred `v0.8.0` P2 items.

- **Reports:** 3 chunk files in this directory
- **New findings:** `0 P0`, `1 P1`, `12 P2`, `34 P3` (**47 new**)
- **Carry-over from `v0.8.0`:** `2` held owner-decision P1s (`API-02`, `SCL-002`), `1` held P3 (`LTB-20`), `70` open P2s confirmed still present in scope.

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

## Notes
- Plus 4 `src/kit/io` edge-case observations from the coverage worker (`setuid` cleared by `fchmod` before write on macOS; 248–255 byte filenames fail temp create; >2 GB single `write` hits macOS `EINVAL`; embedded NUL truncated at C boundary).
- No source files were modified by the audit workers.
