# Button

A push button. Click it, or focus it and press Space or Return.

<img src="../../assets/controls/button.png" width="130" alt="A button labelled Press me">

```swift
let save = ui.button(Msg.save(), to: toolbar)

// in the loop
if e.kind == .control && e.key == "press" && e.source == Access.key(save) {
    saveDocument()
}
```

**Posts** one `press` per click, Space or Return. A disabled button posts nothing.

**Bound to a command**, `ui.button(Msg.undo(), to: bar, for: "edit.undo")`, it shows the command's title, is enabled when the command is, and posts `command` with the id in `e.text` in place of `press`. See [Commands](17-commands.md).

**Busy:** `ui.setBusy(save, to: true)` adds a spinner while work runs. The button still takes presses, so a Cancel stays reachable.

Disable it with `ui.setEnabled(save, to: false)`.
