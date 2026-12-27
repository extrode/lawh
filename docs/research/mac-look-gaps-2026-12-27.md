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
