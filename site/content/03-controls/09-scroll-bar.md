# Scroll bar

A scroll bar on its own, for a view you scroll yourself, such as a [canvas](14-canvas.md). It never moves by itself: it asks, and you answer.

```swift
let bar = ui.scrollBar(to: row)                 // vertical; horizontal: true for the other way
ui.setScrollRange(bar, for: 5000.0, by: 400.0)  // content length, visible length

if e.kind == .control && e.key == "scroll" && e.source == Access.key(bar) {
    ui.setScrollOffset(bar, to: e.y)            // e.x for a horizontal bar
    redrawFrom(e.y)
}
```

A wheel turn over it, a thumb drag, a click in the track or a key when focused **posts** one `scroll` with the offset asked for. The bar shows the offset you then set, in the next frame.

[Scroll views](08-scroll-view.md), [lists](07-list.md) and [text areas](06-text-area.md) have their own bars; you do not add one to them.
