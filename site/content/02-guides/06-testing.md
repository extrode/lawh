# Testing your app

Lawh tests your UI two ways: headless, inside `bayan test`, on any OS; and against a real window, driven from a script. Both find controls the way a screen reader does, by role and name.

> [!NOTE]
> The UI test kit is new in 0.1.0 and is a preview. Its names may change in 0.2.

## A headless test

Keep your window's loop in a module with a `run(ref Platform p)`, as in [your first window](../01-get-started/02-first-window.md). A test runs it on a fake platform:

```swift
import lawh.kit.platform
import lawh.kit.ui.testkit
import lawh.kit.ui.testkit.el
import myapp.main

test "a click ticks Wrap, Space unticks it" {
    UiTest.live(UiStart { width: 400.0, height: 200.0, name: "wrap" }, by: (ref p) => main.run(ref p), for: (ref ui) => {
        ui.expect(el.checkbox("Wrap"), to: .ticked(false), now: true)
        ui.click(el.checkbox("Wrap"))
        ui.expect(el.checkbox("Wrap"), to: .ticked(true), now: true)
        ui.type(" ")
        ui.expect(el.checkbox("Wrap"), to: .ticked(false), now: true)
    })
}
```

`UiTest.live` runs your app and hands the body a session. When the body ends, the app is sent `quit`. Time is fake: a test that waits two seconds takes no time at all.

`UiStart` also takes `languages` (default `["en"]`), so the same test can run in Arabic, `ticks` (how long a check waits, 30 frames), and `hangMs`.

## Find

`el` finds an element in the accessibility tree:

| Finder | Finds |
|---|---|
| `el.button("Save")`, `el.checkbox`, `el.textField`, `el.label`, `el.list`, `el.row`, `el.menuItem` | A control by role and name |
| `el.text("Hello")` | Any element showing that text |
| `el.id("heading")` | The node you gave that test id with `ui.table.setTestId` |
| `el.focused()` | Whatever has focus |
| `el.role(.slider).named("Volume")` | Any role, by name |

Narrow it with `.inside(other)`, `.nth(1)` (counting from 0) and `.named(…)`. A finder that matches nothing fails as `notFound`; one that matches two fails as `ambiguous`, so a test never clicks the wrong Save.

## Act

`ui.click(t)`, `ui.doubleClick(t)`, `ui.rightClick(t)`, `ui.click(t, as: "shift")`, `ui.drag(a, to: b)`, `ui.type("مرحبا")`, `ui.press("shift-cmd-z")`, `ui.fill(t, to: "Aisha")`, `ui.scrollDown(t, by: 120)`, `ui.resize(1200.0, by: 500.0)`, `ui.wait(48)`.

Dialogs and file panels are answered from the test: `ui.replyAlert(1)`, `ui.replyFile(path)`, `ui.cancelFile()`. Input-method typing is `ui.mark(text)` then `ui.commit(text)`.

## Check

`ui.expect(target, to: check)`, where the check is one of `.named(s)`, `.value(s)`, `.ticked(b)`, `.enabled(b)`, `.focused(b)`, `.selected(b)`, `.expanded(b)`, `.selection(start, stop)`, `.count(n)`, `.gone`, or a position and size such as `.leftEdge(x)` or `.frame(x, y, w, h)`.

Checks wait: one that is not true yet is tried again for up to `ticks` frames, so you never sprinkle sleeps. Add `now: true` to check the current frame only.

To look without waiting: `ui.node(t)`, `ui.nodes(t)`, `ui.tree()` (the whole accessibility tree, from 0.2) and `ui.frame()` (what was drawn).

`ui.expectWindow(to: .golden(path))` compares the window with a saved picture.

## When a test fails

A failure stops the test with a report:

```text
ui-gallery T2 — timeout at step 3
  step:    ui.expect(el.id("heading"), to: .named("كل عناصر التحكم"))
  sought:  id heading
  expected: name "كل عناصر التحكم"
  actual:  name "Every control" after 30 frames
  replay:  tab,cmd-2,wait:16,wait:16,…
```

The `replay:` line is every step the test sent. Run it against a real window to watch the failure happen:

```sh
./myapp --size 400x200 --ui-script "tab,cmd-2,wait:16"
```

A test also fails if your app hangs (`appHung`, from 0.2), a handler runs over its [time budget](05-responsiveness.md) (`overBudget`), or the app exits early (`appExited`).

## Fuzzing

Coming in 0.2, and on `dev` now. `UiFuzz.run` plays a list of generated steps through a fresh session and runs your check after each one. When it finds a failure, `UiFuzz.shrink` cuts the steps down to the shortest list that fails the same way, and the session prints its replay line. Generate the steps from a seed, so a failing seed can be run again. [tests/ui-fuzz.test.byn](../../../tests/ui-fuzz.test.byn) is a worked example.

## A real window

Every Lawh app takes `--ui-script`: a comma-separated list of steps posted to the real macOS window as OS events. It is how the replay line above is run, and how Lawh's own end-to-end checks drive the gallery. `--snapshot out.png` renders a frame to a PNG with no window, for picture tests in CI.
