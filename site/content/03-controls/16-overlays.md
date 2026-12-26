# Menus, tips and dialogs

An overlay floats above the window's content: a menu under a button, a tip beside it, or a dialog in the middle of the window. You fill it with ordinary controls.

```swift
// a menu below a button
let menu = ui.overlay(for: editButton, as: .menu)
let _ = ui.button(KitMsg.editCut(), to: menu)
let _ = ui.button(KitMsg.editCopy(), to: menu)

// a tip beside a button
let tip = ui.overlay(for: helpButton, as: .tip, beside: true)
let _ = ui.label(Msg.tipText(), to: tip)

// a dialog in the middle of the window
let dialog = ui.overlay(for: ui.root, as: .modal)
let _ = ui.label(Msg.dialogQuestion(), to: dialog)
let ok = ui.button(KitMsg.dialogOk(), to: dialog)
let cancel = ui.button(KitMsg.dialogCancel(), to: dialog)
```

**Placement:** below the anchor, or beside it with `beside: true`. It flips above (or to the other side) when it would leave the window, and never extends outside it. Anchored on `ui.root`, it is centered.

**Modal:** a `.modal` overlay takes focus, keeps Tab inside it, dims the window under it and blocks the pointer there. When it closes, focus goes back to where it was.

**Popover:** a `.popover` holds any controls, as `v.beginPopover(anchor, for:)` does in a view. Its first control gets the focus and Tab stays inside it, but the window under it is not dimmed or blocked, and Return in it never presses the default button of a dialog or sheet below.

**Closing:** Escape closes the top overlay. A click outside a menu, popover or tip closes it, and so does the window losing focus. Each of these **posts** `dismiss` from the overlay. Close one yourself with `ui.closeOverlay(menu)`, typically when one of its buttons is pressed.

The gallery's [overlay code](../../../src/demos/gallery/gallery.byn) opens all three.

For a system alert with Save, Don't Save and Cancel, use [an alert](18-alerts-and-file-panels.md) instead.
