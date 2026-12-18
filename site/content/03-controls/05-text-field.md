# Text field

A single line of editable text.

<img src="../../assets/controls/text-field.png" width="600" alt="A text field holding hello">

```swift
let name = ui.textField(Msg.fieldName(), to: form, text: "")

if e.kind == .control && e.source == Access.key(name) {
    if e.key == "change" { validate(ui.text(name)) }
    if e.key == "submit" { search(ui.text(name)) }
}
```

The first argument is the field's accessible name, which VoiceOver reads and tests find it by (`el.textField("Name")`).

**Posts** `change` on each edit that changes the text, and `submit` on Return.

**Editing** follows the platform: word and line moves, double- and triple-click selection, undo, the clipboard, and on macOS dead keys, the emoji picker and input methods. The caret moves visually through mixed English and Arabic. See [Text, RTL and BiDi](../02-guides/02-text-and-bidi.md).

Read the text with `ui.text(name)`. Its value and selection are in the accessibility tree.
