# Plan 014: Grid group headers and icon view

**Date:** 2026-12-21  
**Owner:** Lawh  
**Priority:** 0.3 item 14 (Dalil blocker)  
**Size:** L (owner's order)

## Goal

Implement Finder-like group headers (date groups: Today, Yesterday, Last 7 Days, etc.) and an icon/gallery view mode for the grid control, unblocking Dalil's file list.

## Background

From the 0.3 plan (docs/plans/2026-12-20-012-path-to-1-0.md, item 14):
> Group headers (date groups) and an icon view

From owner decisions (docs/decisions/2026-12-20-015-owner-answers-memo.md, item 4):
> Dalil order: clean/dark file list → Open With, Share, Services, tags → sidebar drops, Help menu, scrolling menus → **group headers, icon view**.

From coordination board (2026-12-20):
> Still open from older asks: list drops, `GridOrder` comparator, `process` in ITaskWork, trackpad swipe, `setMaterial`, **group headers / gallery view**, Help menu, scrolling menus.

The grid already has:
- `RowKind.group` in `ICells.rowKind` (spec 017 R27)
- `GridViewRow.group` in `grid-order.byn`
- Group header infrastructure in `GridOrdered` (`headers`, `headerGroup`, `groupAt`, `groupCount`)

Missing:
- `GridMode.icons` (currently only `.rows` and `.cells`)
- Visual rendering of group header rows (sticky headers that span all columns)
- Icon view layout (items as icons, not rows)
- Icon view painting

## Progress

- [x] T1: Add icons mode to GridMode
- [x] T2: Render basic group header rows (rowKind support in GridWindow; sticky overlay is blocked in V3)
- [x] T2a: Fixed group header text to use model column 0 (R27)
- [x] T2b: Fixed rowKinds preservation for cached rows
- [x] T3: Icon view geometry (iconCellWidth, iconCellHeight, iconsPerRow, iconRow, iconColumn, iconRect, iconLabelRect)
- [x] T3a: Fixed iconAt hit-testing (no wrap, RTL support)
- [x] T3b: Fixed RTL iconRect/iconLabelRect using mirrored()
- [x] T4: Icon view painting (basic implementation - icons arranged in grid, each model row as icon)
- [x] T4a: Fixed ghost icons past modelRowCount
- [x] T4b: Skip group headers in fills/grid lines in icon mode
- [x] T5: GridOrder integration in table mode (group-aware icon layout is blocked in V3)
- [x] T6: Public API (setGridMode, setIconSize, setIconSpacing, setIconLabelHeight)
- [x] T6a: Fixed setGridMode to update state.mode
- [x] T6b: Selection support for icon mode (treat .icons as row-based)
- [x] T6c: Fixed uiGridReveal and uiGridRowRect for icon mode
- [x] T6d: Fixed focusCell for icon mode
- [x] T7: Tests — geometry, paint/damage, RTL, selection/rubber band, navigation/copy, AX; 2,791 tests pass
- [x] T8: Demo updates — localized grouped and icon grids, UI tests and `gallery-grids` golden
- [x] T9: Icon image support through `ICells` and real images in the gallery (replacing the bordered placeholders) — 2,801 tests, l10n-check, full laws and final Neon review pass
- [x] T9b: Headless image goldens retain and rasterise fake image pixels — Sol implementation `700144c5`, integrated at `c28c8af8`; 2,811 tests, l10n-check, full laws and final Neon review pass

## Tasks

### T1: Add icons mode to GridMode
- Add `icons` to `GridMode` enum in `src/kit/ui/control/grid.byn`
- Update `ui.grid(..., as GridMode? picks = null)` to accept `.icons`
- Update grid geometry for icon layout (icon size, spacing, label position)

### T2: Render group header rows
- In `grid-paint.byn`, detect when a view row is a group header (`GridViewRow.group`)
- Paint group headers as sticky headers spanning all columns
- Style: background fill, text, appropriate padding
- Support RTL

### T3: Icon view geometry
- Define icon view layout parameters (icon size, label height, horizontal/vertical spacing)
- Compute icon positions in the grid's content box
- Handle selection in icon view (rubber-band, individual icons)

### T4: Icon view painting
- Paint icons at their computed positions
- Paint icon labels below icons
- Paint selection rectangle around selected icons
- Paint hover state

### T5: GridOrder integration
- Verify `GridOrdered` group header support works with the new rendering
- Ensure group headers are positioned correctly in icon view

### T6: Public API
- `Ui.setGridMode(grid, to: GridMode)` to switch between rows/cells/icons
- `Ui.setIconSize(grid, to: f64)` for icon dimensions
- `Ui.setIconSpacing(grid, horizontal: f64, vertical: f64)` for layout

### T7: Tests
- Unit tests for icon view geometry
- Visual tests for group headers and icon view
- AX tests for group headers (AXGroup) and icon view items

### T8: Gallery demo
- Add icon view to the gallery demo
- Show group headers in the grid demo

### T9: Icon images
- `ICells.iconImage` returns an app-owned `Ui.addImage` id, or `0xFFFFFFFF` for no picture; the window asks only when an icon enters and the app announces id changes through cell invalidation.
- `GridWindow` caches ids per visible slot. `GridPainter` emits `ImagePrim` inside `iconRect`; no-picture cells retain the bordered placeholder.
- Image id/rect/alpha changes damage old and new band-clipped rects. Selection, hover, RTL, scaling, clipping and viewport-bounded requests remain covered.
- The gallery's `FileIcons` supplies deterministic stand-ins to fake/golden hosts and real file-type icons to the native demo, reloading on backing-scale changes.

### T9b: Headless image goldens
- Fake image calls carry `empty`, `solid`, RLE or shorter raw premultiplied RGBA payloads; legacy metadata-only calls remain accepted and native hosts are unchanged.
- `UiFrame` owns decoded pixels and rasterises fills, paths and images in transcript order with clipping, scaling, alpha and source-over blending. The no-image raster branch is unchanged.
- Focused parser/raster/live-session tests cover malformed payloads, legacy calls, RLE/raw choice, ordering, clips, scaling and large solid images.
- Refreshed 12 image-bearing UI/Look PNGs and their embedded cases; `gallery-grids` shows four deterministic file icons. Non-image goldens are unchanged.
- Design and verification: `docs/plans/2026-12-21-014-v2b-image-goldens.md`.

## Dependencies

- None (pure Lawh work)

## Blocking

- Dalil's file list (needs group headers and icon view)

## Notes

- Finder reference: group headers are sticky, span all columns, show the group name (e.g., "Today", "Yesterday")
- Icon view: items arranged in a grid of icons with labels below, selectable, with group headers above groups
- The existing `RowKind.group` and `GridViewRow.group` should integrate cleanly
- Icon view should reuse the existing cell text/painting infrastructure where possible

## Files to change

- `src/kit/ui/control/grid.byn` - add GridMode.icons
- `src/kit/ui/control/grid-geometry.byn` - icon view geometry
- `src/kit/ui/control/grid-paint.byn` - group header and icon view painting
- `src/kit/ui/control/grid-window.byn` - icon view window cache
- `src/kit/ui/control/grid-order.byn` - verify group header support
- `src/kit/ui/control/ui.byn` - public API for mode switching
- `src/kit/ui/control/look/controls.css` - default styles for group headers and icon view
- `tests/control-grid-*.test.byn` - new tests
- `src/demos/gallery/gallery.byn` - demo icon view and group headers
