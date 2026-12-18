# Status bar

A strip along the bottom of the window for short messages.

<img src="../../assets/controls/status-bar.png" width="500" alt="A status bar reading Ready">

```swift
let status = control.statusBar(ref ui, to: ui.root, as: Msg.statusReady())
control.setStatus(ref ui, for: status, to: Msg.statusEvent(e.key))
```

Add it to `ui.root`, after your page, so it sits at the bottom. It takes no focus. Add more items to it, such as a line count, by passing the bar as their parent.

These two are free functions in `lawh.kit.ui.control`, not `Ui` methods.
