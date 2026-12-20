# Text area

Several lines of editable text. It scrolls, and stays fast on a 1 MB document.

<img src="../../assets/controls/text-area.png" width="600" alt="A text area with two lines">

```swift
let notes = ui.textArea(Msg.areaNotes(), to: page, text: "line one\nline two")
```

It edits as a [text field](05-text-field.md) does, except Return inserts a line break and no `submit` is posted.

**Posts** `change` on each edit that changes the text.

**Scrolling:** a text area is a scroll view with a block and an inline bar. After each edit or caret move it scrolls the least that shows the caret's line. Only the lines on screen are laid out, so its cost does not grow with the text.

Read the text with `ui.text(notes)`.
