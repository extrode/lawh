# Controls and helpers Midad and Dalil built that Lawh could adopt (scout, 2026-12-27; not yet checked against feat/020-controls)

## Findings

Ranked by how useful each would be to Lawh. Sizes are approximate, from the file lengths the read tool reported. "Covered" means the worktree `feat/020-controls` (`.worktrees/ctl/src/kit/ui/control/`) already adds it.

1. **Breadcrumb path bar**, Dalil, generic, not covered. `dalil/src/window/crumbs.byn:18-745` (~746 lines; `CrumbPopup` at 586). Segments as quiet buttons, a "…" overflow menu for leading segments that don't fit, and a click-to-type path field. Lawh has no segmented path control.
2. **Command-driven context menu**, Dalil, mechanism generic, content app-specific. `dalil/src/window/context-menu.byn:17-1017` (`MenuItem` 17, `ContextMenu` 31, `Submenu` 442). Items run existing command IDs, with ticks, submenus, Open With and Services, and keyboard opening at the cursor row. Partly covered by worktree `popup`, `popup-list` and `menu-button`. Missing: a builder that binds items to commands and keeps enabled state and undo.
3. **Path field with completion list**, Midad, generic, mostly not covered. `midad/src/window/path-box.byn:17-386` (~386 lines). A field over the path. Tab completes a folder name, and the names under the field are listed (10 rows of 24 pt). Worktree `combo` and `search` may cover part of this; check before adopting.
4. **Quick-open picker**, Midad `picker.byn:37-551` and Dalil `palette.byn:42-439`, generic mechanism. A field over a ranked, fixed pool of rows, with focus kept in the field and Up/Down moving the selection. Midad's rank is prefix, then word-run, then subsequence. Dalil's palette adds a recent-first order and dimmed disabled rows. Lawh has no modal filter-over-list overlay; worktree `popup-list` and `search` cover only parts.
5. **Filter field**, Dalil, generic, partly covered. `dalil/src/window/filter-field.byn:11-40` (file ~79 lines). A leading mark swaps between filter and search glyphs (`showMark`, 46-50). A trailing × shows only while the field has text (`showClear`, 38-44). Worktree `search` has a close icon; check overlap.
6. **Caret-anchored call tip**, Midad, generic, not covered. `midad/src/window/call-tip.byn:73` (`CallTip`; file ~149 lines). A multi-line signature box above the line that follows the caret until the call ends. Lawh `tooltip` is pointer-anchored and single-purpose.
7. **Prompt with inline error**, Midad, generic. `midad/src/window/name-box.byn:10-82`. One field, with the reason shown below it and the question staying open until accepted or cancelled. Small and reusable.
8. **Path row with Back/Forward**, Midad, generic. `midad/src/window/path-row.byn:14-95`. Arrows, a folder label, and a name label that keeps its room while folders give way. Pairs with item 3.
9. **Folder disclosure chevrons**, Dalil, generic, possibly covered. `dalil/src/window/chevrons.byn:19-233` (`drawChevrons` 32, `chevronPlan` 68). A smooth outline chevron painted over Lawh's fixed-black pixel triangle in the row color. Worktree `disclosure.byn` may already replace the triangle; I did not read it.
10. **Tab strip**, Midad, covered. `midad/src/window/tab-strip.byn:10-183`. Lawh `tab-bar.byn` already has per-tab close buttons (class `tabClose`), the "edited" suffix and scrolling. Still missing in Lawh: swapping the close glyph for a custom icon (`putCross`, tab-strip.byn:27-35).
11. **Heading bars and outline popover**, Midad, app-specific. `midad/src/window/outline-rail.byn:34` (`RailBars`), 66 (`OutlineRail`), 173 (`OutlineBox`). Markdown-only; low priority.
12. **Title strip**, Midad, small. `midad/src/window/title-strip.byn:9-34`. An empty strip under the title bar that calls `setWindowDrag`. Lawh already has the drag call; little to adopt.
13. **Post-op message strip**, Dalil, app-specific. `dalil/src/window/strip.byn:14-262`. A status-bar line with Details and Undo. Low priority.
14. **Press policy for drags versus sweeps**, Dalil, helper, not a control. `dalil/src/window/press.byn:16-189`. Explorer, Directory Opus and Finder press styles. Generic logic, but it belongs with the grid, not the control collection.

**CSS tricks for molding Lawh controls** (Midad's `midad/src/window/look/midad.css`, 403+ lines; header at line 3 says it compiles with `scripts/compile-look.sh`):
- Kit part selectors: `textInput.textview::part(band|gutter|caret|selection)` (14, and 1-12 for borders).
- Hide a kit divider with `.split.noFiles::part(divider) { display: none }` (68).
- Move the close button to the tab's end with `order: 1`, hide it with opacity unless hovered or edited (45-51). Show the unsaved dot in orange with `tab.edited .tabDot` (53).
- Active tab overlaps the row's bottom border by being 36 pt tall against a 24 pt row (`.tabRow tab:selected`, ~167-172).
- Zero the text view's own border and radius so text fills the window (around 8-12).
- Absolute-position a button over the text (`button.outlineRail`, 19-33).
- Hide one button per state with `display: none` (`.pathRest button.tool`, 198; `.statusNone`, 199).
- Glass mode by making rows transparent under a `.material` class (130-133). Dark mode is a separate block near 360-405.

**Dalil has no CSS.** Its equivalents are code-built:
- `dalil/src/window/look.byn:39` (`dalilLook`) takes Lawh's default sheet and appends `Delta` rules via `dalilRule` (1459). These set width, flex, colors and borders per class name.
- States are toggled by class: `ui.setClass(..., as: "places-hidden")` and similar (`filter-field.byn:42-43`, `icons.byn:462-463`).
- `chevrons.byn:1-5` paints its own outline over Lawh's triangle because the kit's color is fixed.

## Not found / uncertain
- Did not open worktree `disclosure.byn`, `search.byn`, `combo.byn` or `popup-list.byn`, so overlap marks for items 2, 3, 5 and 9 are inferred from file names.
- `midad.css` was read only to about line 224 before the output was capped; the section at 224-403 was checked by grep only.
- `scripts/compile-look.sh` is cited from the CSS header; I did not confirm it exists.