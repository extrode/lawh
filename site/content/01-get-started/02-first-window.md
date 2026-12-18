# Your first window

A window with a text field, a button and a label. Press the button and the label greets whoever is named in the field. The same app ships in the repo as [demo/hello/](../../../demo/hello/).

![The hello window after pressing Greet](../../../docs/assets/screens/hello.png)

## The window

Build the window in a module of its own, so a test can run it too:

```swift
// src/hello/hello.byn
import lawh.kit.locale
import lawh.kit.platform
import lawh.kit.ui.access
import lawh.kit.ui.control
import lawh.kit.ui.render.contract
import lawh.kit.ui.run

public void run(ref Platform p) uses alloc, console, suspend {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    let page = ui.column(to: ui.root)
    let name = ui.textField(Text.verbatim("Name"), to: page, text: "world")
    let greet = ui.button(Text.verbatim("Greet"), to: page)
    let answer = ui.label(Text.verbatim(""), to: page)

    var loop = UiLoop.make()
    while true {
        loop.endTurn()
        let e = loop.next(ref p, busy: false)
        break if e.kind == .quit
        let _ = ui.handle(e, to: ref p)
        if e.kind == .control && e.key == "press" && e.source == Access.key(greet) {
            ui.setText(answer, to: Text.verbatim($"Hello, {ui.text(name)}!"))
        }
        loop.frame()
        ui.frame(to: ref p)
    }
    loop.flush(ref p)
}
```

## The entry point

`main` opens the native window and hands it to `run`:

```swift
// src/app/main.byn
import lawh.kit.platform
import lawh.kit.platform.macos
import hello

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    var options = PlatformOptions.parse(args, for: "Hello, Lawh", at: 400.0, by: 200.0)
    var p = NativePlatform.open(ref options)
    hello.run(ref p)
    return 0
}
```

`bayan run` opens it. `PlatformOptions` gives every Lawh app the same flags: `--size 600x300`, `--title`, and `--snapshot out.png` to render one frame to a PNG with no window.

## What each part does

**Building.** `Ui.makeDefault` makes a window's worth of controls in the default Lawh look. Each builder call takes a parent and returns a `NodeId`. `ui.root` is the window; `column` stacks its children top to bottom.

**Text.** A control never takes a bare string. `Text.verbatim(s)` is text shown as is: user data, a name. Text the user reads in your interface comes from a catalog instead, so it can be translated (see [Localization](../02-guides/03-localization.md)).

**The loop.** One turn takes an event, gives it to `ui.handle`, acts on what the controls posted, and draws. A button press arrives as a `control` event with `key` `"press"`, and `e.source == Access.key(greet)` tells you which button. Control events go into the same queue as the OS's, so they come back through `loop.next` on a later turn.

**The budget.** `UiLoop` times each turn and watches for hangs. Keep the loop quick: work that waits on the OS or grows with the data goes to a task (see [Responsiveness](../02-guides/05-responsiveness.md)).

**Drawing.** `ui.frame` styles, lays out and draws only what changed. While nothing happens, `loop.next` waits and the app does no work at all.

## Test it

The same `run` works under a headless test, so it runs on Linux and in CI:

```swift
// tests/hello.test.byn
import lawh.kit.ui.testkit
import lawh.kit.ui.testkit.el
import hello

test "Greet says hello to the name in the field" {
    UiTest.live(UiStart { width: 400.0, height: 200.0 }, by: (ref p) => hello.run(ref p), for: (ref ui) => {
        ui.expect(el.textField("Name"), to: .value("world"), now: true)
        ui.click(el.button("Greet"))
        ui.expect(el.text("Hello, world!"), to: .count(1))
    })
}
```

`bayan test` runs it. More in [Testing your app](../02-guides/06-testing.md).

Next: [run the gallery](03-gallery.md) to see every control.
