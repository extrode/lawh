# Lawh v0.8.0 Full Codebase & API-Shape Audit (2027-01-02)

Eight-chunk audit of Lawh prior to `v0.8.0` covering API shape, controls/widgets, driver/demos/tests, laws/docs consistency, layout/text/BiDi, platform/accessibility, render/raster/animation, and style/CSS/look.

- **Reports:** 8 chunk files in this directory
- **Totals:** `0 P0`, `14 P1`, `85 P2`, `109 P3` (**208 total**)
- **Disposition:** `12/14 P1` fixed and guarded (`2 P1` held for owner decision: `API-02`, `SCL-002`), `8 P2` fixed and guarded, `1 P3` held for owner decision (`LTB-20`), remaining P2/P3 deferred to post-v0.8.0 backlog.

## Chunk Reports

| Chunk | File |
|---|---|
| API shape | [audit-v080-api-shape.md](audit-v080-api-shape.md) |
| Controls & widgets | [audit-v080-controls-widgets.md](audit-v080-controls-widgets.md) |
| Driver, demos & tests | [audit-v080-driver-demos-tests.md](audit-v080-driver-demos-tests.md) |
| Laws & docs consistency | [audit-v080-laws-docs-consistency.md](audit-v080-laws-docs-consistency.md) |
| Layout, text & BiDi | [audit-v080-layout-text-bidi.md](audit-v080-layout-text-bidi.md) |
| Platform & accessibility | [audit-v080-platform-access.md](audit-v080-platform-access.md) |
| Render, raster & animation | [audit-v080-render-raster-anim.md](audit-v080-render-raster-anim.md) |
| Style, CSS & look | [audit-v080-style-css-look.md](audit-v080-style-css-look.md) |

## Fix & Guard Status Table

All 14 P1 findings, all fixed P2 findings, and all owner-decision items:

| ID | Sev | Summary | Status | Fix Commit (Merge) | Guard / Test File | Guard Commit |
|---|---|---|---|---|---|---|
| `API-01` | P1 | `setFocusable` and `attach` write by slot without checking the node | `fixed` | `9edde2c7` (`341004f6`) | `tests/audit-api-render-text.test.byn` | `9edde2c7` |
| `API-02` | P1 | `.replace` start drops a running critical job (`view/jobs.byn:251`) | `owner-decision` | — | — | — |
| `DDT-01` | P1 | Windows window checks not a release gate and gate list omits them | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/audit-laws-platform.test.byn` | `0c5c6af6` |
| `LAW-01` | P1 | L063 check ran one test that only read the rule list | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/platform-ax-rules.test.byn`, `docs/laws/063-every-tree-keeps-the-rules.md` | `0c5c6af6` |
| `LAW-02` | P1 | L043 / `check-law.sh` could miscount tests when run with `LAWH_TEST_PASSED=1` | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/audit-laws-platform.test.byn`, `scripts/check-law.sh` | `0c5c6af6` |
| `LAW-03` | P1 | Release gate did not report skipped Windows UI suite on both paths | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/audit-laws-platform.test.byn`, `scripts/release-check.sh` | `0c5c6af6` |
| `LTB-01` | P1 | Label with `"\n"` resolved lines as one BiDi paragraph | `fixed` | `9edde2c7` (`341004f6`) | `tests/audit-api-render-text.test.byn` | `9edde2c7` |
| `PLA-001` | P1 | Windows incoming drag and drop did nothing | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/audit-laws-platform.test.byn`, `src/kit/platform/windows/host.test.byn` | `0c5c6af6` |
| `PLA-002` | P1 | Windows outgoing drag never sent `dragEnd` | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/audit-laws-platform.test.byn` | `0c5c6af6` |
| `PLA-003` | P1 | Windows standard menu items did nothing | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/audit-laws-platform.test.byn` | `0c5c6af6` |
| `PLA-004` | P1 | Windows menu chords were never resolved | `fixed` | `0c5c6af6` (`7d2c8002`) | `tests/audit-laws-platform.test.byn` | `0c5c6af6` |
| `RRA-01` | P1 | Damage joined into one rect could blur part of a backdrop | `fixed` | `9edde2c7` (`341004f6`) | `tests/audit-api-render-text.test.byn` | `9edde2c7` |
| `SCL-001` | P1 | Live accent made focused selected list rows unreadable | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn` | `397069fa` |
| `SCL-002` | P1 | Default macOS blue accent text color vs contrast rule (pinned in `tests/live-accent.test.byn:53-62`) | `owner-decision` | — | — | — |
| `SCL-003` | P2 | Live style reload dropped `accentSlot` | `fixed` | `397069fa` (`8e36ba74`) | `src/kit/live/wire.test.byn` | `397069fa` |
| `SCL-006` | P2 | `border: solid` vanished without a diagnostic | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn` | `397069fa` |
| `CW-01` | P2 | Header drag of a column after a hidden column reordered it by itself | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn` | `397069fa` |
| `CW-02` | P2 | Shift+arrow after column/row header click broke up selection | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn` | `397069fa` |
| `CW-04` | P2 | Key pressed while slider thumb held changed value with no `settle` | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn` | `397069fa` |
| `CW-05` | P2 | Events used by text view skipped `Ui.handle` tidying | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn`, `tests/control-textview-input.test.byn` | `397069fa` |
| `CW-06` | P2 | `lastInputByKey` was stale after input used by text view | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn`, `tests/control-textview-input.test.byn` | `397069fa` |
| `CW-29` | P2 | Ctrl+O in a multi-line field on macOS inserted two newlines | `fixed` | `397069fa` (`8e36ba74`) | `tests/audit-style-controls.test.byn` | `397069fa` |
| `LTB-20` | P3 | Overflowing `space-around`/`space-evenly` shift off start edge (pinned by existing test) | `owner-decision` | — | — | — |

### Remaining P2 (77) and P3 (108) Findings

All other P2 and P3 items documented in the 8 chunk reports above are `deferred` to post-`v0.8.0` follow-up work.

## Audit-Fix Commits Summary

- **`9edde2c7`** (merged `341004f6`, branch `fix/audit-api-render-text`): `API-01`, `RRA-01`, `LTB-01` — 11 regression tests passed (`1.02s`).
- **`397069fa`** (merged `8e36ba74`, branch `fix/audit-style-controls`): `SCL-001`, `SCL-003`, `SCL-006`, `CW-01`, `CW-02`, `CW-04`, `CW-05`, `CW-06`, `CW-29` — 13 regression tests passed (`1.21s`).
- **`0c5c6af6`** (merged `7d2c8002`, branch `fix/audit-laws-platform`): `DDT-01`, `LAW-01`, `LAW-02`, `LAW-03`, `PLA-001`, `PLA-002`, `PLA-003`, `PLA-004` + `scripts/build-check.sh` timeout/jobs hardening — 10 regression tests passed (`0.99s`).
