# Checkbox

An on-off choice with a label. The whole control, box and label, is the click target.

<img src="../../assets/controls/checkbox.png" width="150" alt="An unticked checkbox labelled Wrap long lines">

```swift
let wrap = ui.checkbox(Msg.checkboxWrap(), to: page)

if e.kind == .control && e.key == "change" && e.source == Access.key(wrap) {
    setWrapping(ui.ticked(wrap))
}
```

**Posts** one `change` when a click or Space flips it. Read the state with `ui.ticked(wrap)`; set it with `ui.setTicked(wrap, to: true)`, which posts nothing.

**Bound to a command**, with `for: "view.wrap"`, it shows the command's title and tick, and posts `command` without flipping itself: your app sets the command's tick with `ui.commands.setTicked`. See [Commands](17-commands.md).

**Parts** for styling: `ring-area`, `box`, `mark`.
