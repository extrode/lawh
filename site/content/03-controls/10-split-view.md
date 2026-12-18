# Split view

Two panes with a divider the user drags to share the space between them.

```swift
let split = ui.splitView(to: page)              // side by side; horizontal: false to stack them
let first = ui.part(split, as: "first") ?? panic("no first pane")
let second = ui.part(split, as: "second") ?? panic("no second pane")
let _ = ui.label(Msg.paneFirst(), to: first)
let _ = ui.label(Msg.paneSecond(), to: second)
```

The first pane is at the start side: the left in English, the right in Arabic.

Drag the divider, or focus it with Tab and use the arrows (10 points a step), Home and End. Neither pane goes below 40 points, and the first pane keeps its share when the window resizes.

**Posts** one `split` per move, the divider's position in `e.x` (or `e.y` when stacked). `ui.splitPosition(split)` reads it.

**Parts:** `first`, `second`, `divider`, and the divider's `line` and `grip`.
