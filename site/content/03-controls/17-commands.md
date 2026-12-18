# Commands

A command is one action with a title, a shortcut and a state, such as Undo. Bind buttons, checkboxes and keys to it, and they stay in step.

```swift
ui.commands.add("edit.undo", as: KitMsg.editUndo(), by: "cmd-z")
let undo = ui.button(KitMsg.editUndo(), to: toolbar, for: "edit.undo")

// in the loop: the button and ⌘Z both arrive here
if e.kind == .control && e.key == "command" && e.text == "edit.undo" {
    undoLast()
    ui.commands.setEnabled("edit.undo", to: canUndo())
}
```

A bound control shows the command's title, and is enabled (and, for a checkbox, ticked) when the command is. Pressing it, or the shortcut, **posts** `command` with the id in `e.text`.

Shortcuts are written as Lawh names chords: `cmd-s`, `shift-cmd-z`, `alt-left`.

| Call | Does |
|---|---|
| `ui.commands.add(id, as: title, by: shortcut)` | Adds a command |
| `ui.commands.setEnabled(id, to: b)` | Enables or disables it and every bound control |
| `ui.commands.setTicked(id, to: b)` | Ticks or clears it, for bound checkboxes |
| `ui.commands.command(id)` | Reads it back |

The gallery's language buttons are commands bound to <kbd>⌘1</kbd> to <kbd>⌘4</kbd>.
