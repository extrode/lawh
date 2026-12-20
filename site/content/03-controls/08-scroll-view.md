# Scroll view

A box whose content can be larger than the box. The gallery's whole page is one.

```swift
let view = ui.scrollView(to: page)
let content = ui.part(view, as: "content") ?? panic("a scroll view has a content part")
let _ = ui.label(Msg.longText(), to: content)
```

Put your controls in the `content` part, not in the view itself. How far it scrolls comes from the content's size.

The wheel or trackpad, the bars, a click in a track, and, when focused, the arrows, Page Up and Down, Home and End all scroll it.

**Posts** one `scroll` per move, with the offsets in `e.x` and `e.y`.

**From the app:** `ui.scrollTo(view, at: 0.0, by: 400.0)` scrolls to an offset; `ui.scrollOffset(view)` reads it.

**Parts:** `content`, `bar-block` (the vertical bar in English) and `bar-inline`. In a right-to-left language the block bar moves to the left side.

For a long list of same-height rows, use a [list](07-list.md): it only builds the rows on screen.
