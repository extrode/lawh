# Accessibility

Every Lawh control is in the platform's accessibility tree from the moment you build it. On a Mac, VoiceOver reads it. You do not register anything or keep a second tree in step.

## What you get for free

- **One tree.** The accessibility tree is the node tree, published after each frame. A control you add, remove or rename is added, removed or renamed for VoiceOver in the same frame. Lawh's tests check the two trees match after every change.
- **Names.** A button's or checkbox's label is its name. A text field and text area are named by the `Text` you pass (`ui.textField(Msg.fieldName(), …)`). Names follow the language, so they are translated with the rest.
- **Roles and state.** Buttons, checkboxes, fields, lists and rows, progress bars, menus and dialogs have their roles. Ticked, enabled, focused, selected and expanded state, a field's value and selection, a progress bar's range, and a row's place in its list ("3 of 20") are published as they change.
- **Keyboard.** Tab and Shift-Tab move focus through every focusable control. Space and Return press a button, Space ticks a checkbox, the arrows, Home, End and Page keys move through a list. A focus ring shows when focus moved by keyboard, not by mouse.
- **Dialogs.** A modal overlay takes focus, keeps Tab inside it, and gives focus back to where it was when it closes. Escape closes it.
- **The system's settings.** The default look follows light and dark, increased contrast and the accent color. With "Reduce motion" on, progress and spinners stand still.

## What you do

**Name pictures that mean something.** An icon or image is left out of the tree unless you name it:

```swift
let warn = ui.icon(to: row, path: warningPath(), name: Msg.warningIcon())
let flourish = ui.icon(to: row, path: flourishPath(), decorative: true)
```

**Describe a canvas.** A canvas is yours to draw, so you also say what it is. `setAccess` gives it a value, range, tick or selection; `setFocusable` puts it in the tab order:

```swift
let meter = ui.canvas(to: page, name: Msg.levelMeter())
ui.setAccess(meter, to: AxCaps { range: AxRange { low: 0.0, high: 100.0, now: level } })
ui.setFocusable(meter, to: true)
```

**Announce what happened.** When something changes that the user cannot see from where focus is, such as a save finishing, ask VoiceOver to say it:

```swift
p.announce(ui.catalogs.resolve(Msg.savedFile(name), for: ui.locale).text)
```

**Disable, don't hide.** `ui.setEnabled(node, to: false)` keeps a control in the tree, greyed out, and out of the tab order. VoiceOver users can still find it and learn why.

## Test it

The tree is what a UI test reads, so a test that finds `el.button("Save")` is also checking that VoiceOver can find it by that name. See [Testing your app](06-testing.md). From 0.2, `ui.tree()` in a test gives you the whole published tree.

## Not there yet

VoiceOver basics work: names, roles, values, focus and announcements. Rotor navigation by heading, custom actions and the Windows and Linux accessibility APIs are not built yet.
