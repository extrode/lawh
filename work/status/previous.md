# Previous Task: V3 sticky group headers and group-aware icon layout

**Status:** COMPLETED 2026-12-22 on `feat/grid-group-headers-icon-view`

## What was done
- Owner approved (2026-12-22): the boundary API `ICells.groupHeaderCount`/`groupHeaderRow` plus `GridOrder` getters; a per-grid pinned-header style `GridStickyGroups { pushUp (default), swap, off }` via `ui.setGridStickyGroups(grid, to:)`; and an O(G) exact grouped-icon prefix rebuild, unbounded G. The owner saw the mockups in `tmp/v3-options/` (git-ignored).
- Sol `012e6803` (merge `bf9676c2`): the boundary API, validation/caching, push-up headers, grouped icons (`grid-groups.byn`), hits, selection, copy, damage, AX.
- Opus `lead-api-6uly` (merge `346d68b2`): the 3-style enum, the defensive pinned clip, the pinned-repaint early return, `iconSelected` in input, and 7 tests (swap, runtime switching, push-up clip, frozen rows, icon drop ring/scroll, AX show, 300-group scroll).
- Neon: the first review found 1 high (later shown not to reproduce: the contained chunk was already clipped), test gaps and 2 lows. The re-review is merge-ready with 0 findings.

## Verification
- `"$B" test`: **2,828 passed** (from 2,811 before V3). l10n-check fresh. Full laws: **All laws hold (36 enacted, 19 proposed)**. Structure audit: 0 errors.

## Open
- None for V3. Plan 014 has no unchecked items left.
