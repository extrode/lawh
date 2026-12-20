# Label

A line or paragraph of text. It wraps when its box is narrower than the text, and keeps mixed English and Arabic in reading order.

<img src="../../assets/controls/label.png" width="590" alt="A label with English and Arabic text">

```swift
let hint = ui.label(Msg.sampleLabel(), to: page)
ui.setText(hint, to: Msg.statusReady())
```

The text is also the label's accessible name. `ui.setText` changes both.

Style it with a class: `title`, `heading`, `strong`, `secondary`, `caption`, `small` or `mono` in the default look.

```swift
ui.table.addClass(hint, to: "secondary") catch {}
```

A label posts nothing and takes no focus.
