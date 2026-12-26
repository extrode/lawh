# Controls

Every control is one builder call on `Ui`. It takes the parent node and returns the new control's `NodeId`, which you keep to read the control, change it, or tell its events apart.

![Every control in the gallery](../../../docs/assets/screens/gallery-en.png)

| Control | Call | Posts |
|---|---|---|
| [Label](02-label.md) | `ui.label(text, to:)` | nothing |
| [Button](03-button.md) | `ui.button(text, to:)` | `press`, or `command` |
| [Checkbox](04-checkbox.md) | `ui.checkbox(text, to:)` | `change`, or `command` |
| [Text field](05-text-field.md) | `ui.textField(name, to:, text:)` | `change`, `submit` |
| [Text area](06-text-area.md) | `ui.textArea(name, to:, text:)` | `change` |
| [List](07-list.md) | `ui.list(to:, by: rowHeight)` | `select`, `open` |
| [Scroll view](08-scroll-view.md) | `ui.scrollView(to:)` | `scroll` |
| [Scroll bar](09-scroll-bar.md) | `ui.scrollBar(to:)` | `scroll` |
| [Split view](10-split-view.md) | `ui.splitView(to:)` | `split` |
| [Progress and spinner](11-progress-and-spinner.md) | `ui.progress(to:)`, `ui.spinner(to:)` | nothing |
| [Icon](12-icon.md) | `ui.icon(to:, path:)` | nothing |
| [Image](13-image.md) | `ui.image(to:, id:)` | nothing |
| [Canvas](14-canvas.md) | `ui.canvas(to:)` | raw input |
| [Status bar](15-status-bar.md) | `control.statusBar(ref ui, to:, as:)` | nothing |
| [Menus, tips and dialogs](16-overlays.md) | `ui.overlay(for:, as:)` | `dismiss` |
| [Alerts and file panels](18-alerts-and-file-panels.md) | `p.alert(…)`, `p.chooseFile(…)` | `alertReply`, `fileChosen` |
| [Disclosure](19-disclosure.md) | `ui.disclosure(title, to:)` | `toggle` |
| [Combo box](20-combo-box.md) | `ui.comboBox(name, to:, from:, text:)` | `change`, `submit` |
| [Document tabs](21-document-tabs.md) | `ui.tabBar(to:)`, `ui.addTab(title, to:)` | `tabSelect`, `tabClose`, `tabMoved` |

`ui.row` and `ui.column` lay controls out, and `ui.separator(to:)` draws a line between groups; see [Layout and styles](../02-guides/01-layout-and-styles.md). [Commands](17-commands.md) tie buttons and shortcuts to one action.

## Control events

A control tells you what happened by posting a `control` event into the same queue as the OS's events. It comes back through `loop.next` on a later turn:

```swift
let e = loop.next(ref p, busy: false)
let _ = ui.handle(e, to: ref p)
if e.kind == .control && e.source == Access.key(save) && e.key == "press" {
    // Save was pressed
}
```

`e.key` names what happened; `e.source` is the control, compared with `Access.key(node)`. Some events carry numbers in `e.x` and `e.y` (a list's row, a scroll offset) or text in `e.text` (a command's id).

When the app changes a control itself (`ui.setTicked`, `ui.focusRow`, `ui.setText`), nothing is posted: you already know.

## Things every control has

- `ui.setEnabled(node, to: false)` greys it out. A disabled control takes no focus and posts nothing.
- `ui.focus(node, by: true)` moves keyboard focus to it.
- `ui.table.addClass(node, to: "name")` gives it a class your stylesheet can style.
- `ui.table.setTestId(node, to: "id")` gives it an id a test can find with `el.id("id")`.
- Every control is in the accessibility tree. See [Accessibility](../02-guides/04-accessibility.md).
