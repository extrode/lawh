# Plan 014: new code versus Neon's connections

## Review status

An early fresh Neon attempt (`neon-think2`, high effort, 8 rounds) returned no report. A later `neon-think1` review did return three findings: RTL icon drag coordinates, group-only cache invalidation, and related dirty marking. Those were fixed with focused regressions. Its follow-up verified those fixes and found one more issue: arrowsSelect=false cursor movement could replace the selection when corrected off a group header. That is fixed too, with a regression preserving the selected rows. The follow-up found no issue in the RTL drag, group invalidation, icon autoscroll, or RTL cursor-key changes.

A final `neon-think1` review of the complete V1 working diff returned **no findings**. The executable comparison is `docs/handoffs/2026-12-21-014-new-vs-previous.md` (base `a35a6e1f`). Verification after the fixes: **2,797 tests passed** and `bash scripts/l10n-check.sh` passed. The final full laws run on the exact pre-commit tree printed **All laws hold (36 enacted, 19 proposed)**.

## Connection diff

| Earlier Neon connection | Previous code | New code | State |
|---|---|---|---|
| `ICells.rowKind` → row cache → group painter | `GridWindow.rowKinds`, indexed through an ordinary cell slot | Per-row `rowKindKeys`, `groupTexts` and `groupRuns`; ordinary group cells are never filled | **Changed, preserved.** Group text survives horizontal scroll and column-ring reshape without another `text` call. |
| Group text uses model column 0, not display column 0 | Display-order lookup followed by `w.has` / `w.run` | `groupRow` asks `cells.text(grid, at: row, for: 0)` directly; `groupHeader` reads `groupRun` | **Changed, preserved.** Works when model column 0 is offscreen or reordered. |
| Group rows skip ordinary fills and grid lines | Skip checks in the fill and row-line loops | Same checks, plus selection runs, active rings and segmented column lines | **Strengthened.** No selection or vertical line crosses a group strip. |
| Group damage covers the whole strip | Entered ordinary cell rect | `GridPaint.entered` special-cases a held group and damages its full strip in each applicable band | **Changed, preserved.** Independent of the entered display column. |
| Group rows are skipped by navigation and copy (R27) | No complete connection | Copy asks `rowKind` and omits header rows; key moves carry direction/shift into a pre-paint frame check | **New.** Offscreen targets are corrected before the single `select` post; still frames do no active-row `rowKind` call. |
| Icon geometry distinguishes icon rows from model rows | `rowCount` held icon rows; `modelRowCount` held model rows | Same distinction, with frozen table state ignored in icon mode and offset scrolling applied to every icon row | **Preserved and fixed.** `iconRect`, `iconLabelRect`, `rowWindow`, `rowRect` and reveal agree. |
| Icon window ring holds model rows | `need *= iconsPerRow`; `rows` stores the model range | Retained; only model column 0 is filled, at its reordered display column | **Strengthened.** One label request per visible item, not per table column. |
| Icon hit-testing excludes trailing gaps and mirrors RTL | `iconAt` plus mirrored icon/label rects | Adds local icon+label bounds checks, last-icon spacing packing and RTL marquee coordinates | **Strengthened.** LTR/RTL geometry and gap tests pass. |
| Icon paint has no ghost items and selects items | Model-row bounds check; icon-square background | Bounds check retained; selection/hover/focus cover icon + label; labels use model column 0 | **Changed, preserved.** Selected white text no longer sits on an unpainted white label. |
| Icon selection is row-based | `.icons` shared `.rows` selection paths | Adds `iconsPerRow` to `GridShape`, visual-row arrow/page movement and a 2D rubber band | **Strengthened.** Non-contiguous items in one marquee are selected without visiting all model rows. |
| Public mode/reveal/rect/focus connections | `setGridMode`, `uiGridReveal`, `uiGridRowRect`, `focusCell` | Mode changes normalize selection; icon reveal is vertical only; row rects map model → icon; `cellTextRect` uses the label | **Changed, preserved.** |
| Entered icon damage uses icon geometry | Table-cell damage could use model rows as icon rows | `GridPaint.entered` maps model row → icon row/column and damages icon + label | **Fixed.** |
| AX exposes group headers and icon items | No complete records | Table headers publish `AXGroup`; icon items publish held `AXCell` values with selection/focus | **New.** Group-aware icon layout remains open below. |
| Gallery demonstrates the new modes | No grid demo | Localized grouped and icon grids, UI assertions and `gallery-grids` raster golden | **New.** |

## Additional findings fixed during this verification

- A tree-column change or column-ring growth re-asked group text; dedicated group runs now survive both.
- Icon rects ignored `offsetBlock` when stale frozen-row counts were present; icon mode now ignores frozen table state consistently.
- Icon entry damage, public text rects and rubber-band selection still used table-row geometry; all now have icon-specific paths and tests.
- Deferred group navigation initially risked duplicate `select` events and idle `rowKind` calls; navigation now posts once after correction and pending checks are event-driven.
- Fresh review found physical RTL drag X reaching logical sweep code, group-only rows escaping `rowsFrom`/`cellsIn` invalidation, and icon autoscroll mixing model and visual rows; all three now have regressions.
- Cursor-only (`arrowsSelect=false`) navigation corrected off a header now moves active/anchor without replacing the existing selection.

## Connections still open

1. **Sticky table headers:** there is still no scroll-offset → current-group connection. Headers paint at their natural row positions only. Tracked in `work/todo.md` and tasklist V3.
2. **Group headers in icon mode:** `rowKind` is cached, but model rows still map directly to icon slots. Group rows are skipped, leaving blank slots rather than full-width headers above groups; icon AX also skips them. Tracked in V3.
3. **Real icon images:** completed in V2 / plan T9. `ICells.iconImage` supplies app-owned ids, the window caches them, and image prims carry id/rect/alpha damage. The final Neon review found no high/medium issues; 2,801 tests, l10n-check and all laws pass.

## V2 review and V3 design

Neon's final V2 review found no high/medium correctness findings. Its first V3 design proposed capped backward scans and estimated icon geometry above 4,096 rows; Neon's follow-up rejected both because they violate exact scrolled geometry and viewport-bounded work. The corrected V3 direction is an explicit, app-supplied group-boundary index with binary-search geometry, never a hidden O(N) scan or an estimate. Sticky hits must resolve to the header rather than the occluded row, and same-rect sticky text changes need explicit pinned-rect damage. Neon's final gate blocked V3 on owner approval of that public API and the O(G) grouped-icon rebuild cost; see `docs/plans/2026-12-21-014-v3-sticky-group-layout.md` and the coordination board.

For V2b, Neon designed fake-only `solid`/RLE image payloads and ordered rasterisation. The implementation plan corrects its stale session/premultiply notes against the current source and adds a shorter-`raw` fallback so pathological RLE cannot expand a transcript: `docs/plans/2026-12-21-014-v2b-image-goldens.md`.

Neon reviewed Sol's completed V2b diff (`3d119f2d...700144c5`) and found no high/medium issues. It checked payload sizing and validation, legacy calls, ownership, transcript ordering, the unchanged no-image branch, shared sampling, premultiplied alpha, clipping/scaling, focused tests and golden scope. The main session integrated the reviewed commit at `c28c8af8` and ran the standard full laws gate itself: **All laws hold (36 enacted, 19 proposed)**. Sol's custom proof summary was not treated as that verdict.
