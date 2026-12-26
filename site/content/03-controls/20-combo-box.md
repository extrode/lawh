# Combo box

A text field with a list of likely answers. The user may pick one or type something else; for a fixed set of answers use a choice.

```swift
let font = v.combo(Msg.fontName(), from: move fonts, for: .fontChanged, submit: .fontChosen, text: "Menlo")

let name = c.text(font.field)
```

Its value is the text. The first action comes at every change, typed or picked; `submit` comes at Return with the list shut.

**The list** opens with its button or ↓ (also ↑ and F4 on Windows). ↑ and ↓ highlight an item, Return takes it, Esc shuts the list. It shows at most ten items at a time and scrolls. It is not filtered: while the user types, the first item that starts with the text is highlighted.

**Suggesting as the user types:** give the items that fit with `c.setItems(font, to:)`, then show them with `c.openItems(font)`.

On `Ui` it is `ui.comboBox(name, to:, from:, text:)`, which **posts** `change` and `submit`.

**Parts** for styling: `field`, `button` and `chevron`.
