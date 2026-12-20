# Progress and spinner

A progress bar shows how far along work is. A spinner shows that work is happening, when you cannot say how far.

```swift
let bar = ui.progress(to: page, value: 0.0)       // max: 1.0 by default
ui.setProgress(bar, to: 0.4)

let waiting = ui.progress(to: page, indeterminate: true)
let _ = ui.spinner(to: row)
```

An indeterminate bar slides a segment along its track; a spinner lights its three dots in turn. Both stand still while the user has "Reduce motion" on, and both stop asking for frames while they are off screen, so an idle window stays idle.

Neither takes focus or posts anything. A progress bar's value and range are in the accessibility tree.

**On a control:** `ui.setBusy(button, to: true)` adds a spinner inside a button or row and marks it busy; `false` removes it. To show it only when work runs past 300 ms, use `ui.bindBusy`; see [Responsiveness](../02-guides/05-responsiveness.md).
