# Document tabs

A bar of tabs for documents the user opens and closes. For the panes of one part of a window, use a choice shown as tabs.

```swift
let bar = v.tabs(Msg.documentsName(), moved: .tabMoved)
let report = v.addTab(Text.verbatim(file.name), to: bar, for: .show(file.id), closing: .close(file.id))
c.setTab(bar, to: report)
```

**Closing:** `closing` comes when the user presses the × or clicks the tab with the middle button. The tab stays until you call `c.remove(report)`, perhaps after asking to save. Without `closing` a tab has no ×. When the focused tab goes, the focus moves to the next one, else to the one before; which tab is shown is yours to set.

**Unsaved changes:** `c.setEdited(report, to: true)` shows a dot in the place of the ×, and screen readers say "edited".

**Moving:** the user drags tabs to reorder them. `moved` comes once, when the drag ends; `c.index(report)` tells the new place.

**Keys:** the bar is one Tab stop, on the shown tab. ← and → show the tab on their side (Home and End go to the ends on Linux).

On `Ui` it is `ui.tabBar(to:)` with `ui.addTab(title, to:)`. Each tab **posts** `tabSelect` and `tabClose`, and `tabMove` at each step of a drag; the bar posts `tabMoved` when it ends, `e.x` the new place and `e.y` the old.
