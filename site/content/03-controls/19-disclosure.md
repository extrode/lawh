# Disclosure

A title that shows or hides what is under it: options few people need. While it is shut, what is inside keeps its state.

```swift
let more = v.beginDisclosure(Msg.moreOptions(), for: .moreOpened, shown: false)
let hidden = v.check(Msg.hiddenFiles(), for: .hiddenFiles)
v.endDisclosure(more)
```

**Opening and shutting:** a click on the title or Space. → opens and ← shuts it, the other way round in a right-to-left window. Return works on Windows only; elsewhere it is the default button's. When it shuts with the focus inside, the focus goes to the title.

**From code:** `c.isOpen(more)` reads it and `c.setOpen(more, to: true)` sets it, without the action.

On `Ui` it is `ui.disclosure(title, to:, shown:)`, which **posts** `toggle` with `e.x` 1 when it opened and 0 when it shut.

**Parts** for styling: the node has the class `disclosure-box`, and holds the title (role `disclosure`) and the body.
