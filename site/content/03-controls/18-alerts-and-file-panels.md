# Alerts and file panels

A document app needs the window title, the unsaved-changes dot, a "Save changes?" alert and the system's open and save panels. They are calls on the `Platform`, and each answer comes back later as an event, so your loop never waits on the user.

| Call | Shows | Answer |
|---|---|---|
| `p.setTitle("notes.txt — Midad")` | The window title | |
| `p.setEdited(on: true)` | The dot in the close button | |
| `p.wantCloseRequests(on: true)` | Close and Quit ask first | `closeRequest`, `quitRequest` events |
| `p.alert(message, as: detail, for: [save, dontSave, cancel])` | An alert with those buttons | `alertReply`, `e.x` the button's index |
| `p.chooseFile(save: false)` | The open panel | `fileChosen`, `e.text` the path, `""` if cancelled |
| `p.chooseFile(save: true, as: "Untitled.txt")` | The save panel | the same |

The first alert button is the default; one named Cancel also takes Escape. Pass the button words from your catalog, in the user's language.

## Closing with unsaved changes

```swift
// words() resolves a catalog message to the user's language
string words(Text t, for ref Ui ui) uses alloc => ui.catalogs.resolve(t, for: ui.locale).text

if e.kind == .closeRequest {
    if edited {
        p.alert(words(Msg.saveChanges(), for: ref ui), as: words(Msg.saveChangesDetail(), for: ref ui),
                for: [words(Msg.save(), for: ref ui), words(Msg.dontSave(), for: ref ui), words(Msg.cancel(), for: ref ui)])
    } else {
        p.closeWindow()
    }
}
if e.kind == .alertReply {
    if e.x == 0 {                                 // Save
        save()
        p.closeWindow()
    }
    if e.x == 1 { p.closeWindow() }           // Don't Save
}                                             // Cancel: nothing
```

While a save runs in a task, let `CloseGuard` hold the window open; see [Responsiveness](../02-guides/05-responsiveness.md).

## In tests

A test answers for the user: `ui.replyAlert(1)`, `ui.replyFile(path)`, `ui.cancelFile()`. See [Testing your app](../02-guides/06-testing.md).

On macOS the alert and panels are app-modal for now, not sheets: the window does not redraw while one is open.
