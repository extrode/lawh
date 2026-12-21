# Current Task: Add icon image support

**Task:** Add icon image support through `ICells` and replace the icon view's bordered placeholders with real images

**From:** work/tasklist.md V2 (plan 014 T9)

**Started:** 2026-12-21 (session 4)

**Restart note:** V1 has been reviewed and verified; commit it before starting these V2 edits. The earlier stop/review state is in `docs/handoffs/2026-12-21-session-4-handoff.md`.

## Dependencies
- V1 is complete: 2,797 tests, l10n-check, final Neon review and all enacted laws pass.
- The gallery already has separate grouped-table and icon grids with localized text.

## What to do
1. Reuse the kit's existing decoded-image mechanism or add the smallest `ICells` icon hook that fits its ownership rules.
2. Paint the image inside `GridGeometry.iconRect`, preserving selection, hover, RTL, clipping and entered-cell damage.
3. Supply real file icons in `src/demos/gallery/gallery.byn`; keep text catalog-localized.
4. Add image/no-image, scale, RTL and virtualization tests and refresh the affected golden.

## Files to modify
- `src/kit/ui/control/grid.byn` / `grid-window.byn` (only if the image hook needs cached data)
- `src/kit/ui/control/grid-paint.byn`
- `src/demos/gallery/gallery.byn`
- `tests/control-grid-icon.test.byn` and the UI golden cases

## Separate follow-up
Sticky headers and group-aware icon-row layout are V3, not prerequisites for real images in the existing icon grid.
