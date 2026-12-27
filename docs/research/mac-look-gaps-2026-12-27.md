# macOS look: the owner's list (2026-12-27)

Asked for, on top of the control audit (`mac-look-audit-2026-12-27.md`, being written). Today's state is from the
spec 024 draft (`docs/mac-look-spec` branch) and the source.

| Item | Today | Wanted |
|---|---|---|
| Context menu | `Platform.popUpMenu` is a native `NSMenu`; menus the kit draws are flat and opaque | Native look with translucency |
| Tabs | Underline bar | Pane tabs as a segmented pill; document tabs as Safari/Finder |
| Grid / list / tree | Flat header, 1 px borders, square selection | Better; hairlines, inset rounded selection; audit features against `NSTableView` |
| Split view | 1 px divider | Native divider, drag, collapse; audit against `NSSplitView` |
| Sidebar, window background | Only the sidebar material is wired (`material.byn`, `Platform.setMaterials`) | Translucent sidebar and backgrounds |
| "More? Look thoroughly" | | Sweep the whole surface, not only controls |

The sweep must cover at least: toolbar and title bar; Settings window; sheets, popovers, popup lists, tooltips;
materials per surface; shadows; 0.5 pt hairlines; focus glow; animations; overlay scroll bars; symbols and fonts; the
user's accent color; inactive-window graying; Reduce Transparency and Increase Contrast; cursors and scrolling feel.

This request approves system materials and translucency. Toolbar and control sizes: the app chooses, Lawh offers both
(decision 022). Measure memory: the visible-window budget does not move without the owner.

## Audits against AppKit (features, by reading; nothing here was asked of an app)

**`NSSplitView`.** Same: thin line, drag from a wider area than the line, least and most lengths, collapse by drag past
half and by double click, a pane that keeps its length on resize (`SplitLimits`), collapse from code, keyboard steps.
Missing: more than two panes in one view (nest them), holding priorities finer than "this one keeps its length",
remembering positions by name (`autosaveName`), an animated collapse, and the inset, full-height sidebar of
`NSSplitViewController`.

**`NSTableView`, `NSOutlineView`.** Same: header sort, column resize, reorder and hiding, fit to content, stripes, inset
rounded selection, groups with floating titles, tree with disclosure, type to find, cell editing, row and cell drag, row
icons, right to left. More than AppKit: cell ranges as in a sheet, an icon grid.
Missing: rows of different heights, swipe actions on rows, remembering columns by name, animated insert and remove,
a menu of columns on the header (an app builds it), a source-list style that sits on the sidebar material.

**`NSToolbar`.** Lawh has no bridge to it. An app draws its toolbar in the title bar's row (`demo/title-bar`), with
`.titleBar` as the material behind it.
