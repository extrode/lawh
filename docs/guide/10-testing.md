# 10. Testing without a screen

`run` takes any `Platform`, so a test can be the user: it finds controls the way a person does, by what they are called,
and presses them. No window opens and nothing waits for real time. A test takes milliseconds, once it is compiled.

```console
$ bayan test
$ bayan test --only "added"
```

`--only` runs the tests with these words in their name.

## The quickest: `act` alone

A test file beside the code it tests, `src/reading/reading.test.byn`, sees everything in that module:

<!-- quote: samples/10-tests/src/reading/reading.test.byn -->
```bayan
test "a book is added once, and an empty field adds none" {
    var v = View<Act>.detached()
    var r = Reading.build(ref v)
    r.act(ref v.controls, for: .add)
    assert r.books.length == 0
    v.controls.fill(r.title, with: "Kalila")
    r.act(ref v.controls, for: .add)
    assert r.books.length == 1
    assert v.controls.text(r.title) == ""
}
```

There is no window, so nothing can be clicked. Use it for what `act` decides.

## As a user meets it

Tests in `tests/` see only what is `public`, and `run` is enough:

<!-- quote: samples/10-tests/tests/reading.test.byn -->
```bayan
test "a book is added, read and removed" {
    UiTest.live(start(), by: (ref p) => reading.run(ref p), for: (ref ui) => {
        add("Kalila", to: ref ui)
        ui.click(el.checkbox("Kalila"))
        ui.expect(el.checkbox("Kalila"), to: .ticked(true))
        ui.click(el.role(.button).saying("reading:remove-book"))
        ui.expect(el.checkbox("Kalila"), to: .gone)
    })
}
```

`UiTest.live` runs your app beside the test, in a window in memory. The helpers it uses:

<!-- quote: samples/10-tests/tests/reading.test.byn -->
```bayan
UiStart start() uses alloc => UiStart { width: 480.0, height: 320.0, name: "reading list" }

void add(string title, to ref UiSession ui) uses alloc, console, suspend {
    ui.fill(el.role(.textInput), to: title)
    ui.type("\n")
}
```

**Finding.** `el` describes a control:

| | Finds |
|---|---|
| `el.button("Save")`, `el.checkbox(…)`, `el.textField(…)`, `el.label(…)`, `el.list(…)` | By kind and name |
| `el.role(.button).saying("reading:add")` | By catalog message, in any language: the `--space` of chapter 9, then the id |
| `.inside(el.list("Results"))`, `.nth(1)` | One of several; `nth` counts from 0 |
| `el.focused()` | The one with the focus |

No match, or two, fails the test and lists what there is.

**Doing.** `ui.click`, `ui.type("text")`, `ui.press("cmd-s")`, `ui.fill(field, to:)`, `ui.drag`, `ui.scrollDown`,
`ui.resize`, `ui.pickMenu("save")`. Return is typed, `ui.type("\n")`; `ui.press("return")` is refused.

**Checking.** `ui.expect(target, to: check)`, where the check is `.named(…)`, `.value(…)`, `.ticked(true)`,
`.enabled(false)`, `.focused(true)`, `.count(2)`, `.gone` and more. It gives the app up to 30 frames to get there; `now:
true` looks once. After work in the background, call `ui.settle()` first (chapter 8).

Finding by message makes one test serve every language:

<!-- quote: samples/10-tests/tests/reading.test.byn -->
```bayan
test "the same test in Arabic" {
    var arabic = start()
    arabic.languages = ["ar"]
    UiTest.live(arabic, by: (ref p) => reading.run(ref p), for: (ref ui) => {
        add("كليلة", to: ref ui)
        ui.expect(el.role(.text).saying("reading:book-count"), to: .named("كتاب واحد"))
        ui.click(el.role(.button).saying("reading:remove-book"))
        ui.expect(el.checkbox("كليلة"), to: .gone)
    })
}
```

## The whole window as text

A *golden* is a file with what the window should be. A tree golden lists every control, with name, state and place:

<!-- quote: samples/10-tests/testdata/two-books.txt -->
```text
window (0,0 480×320)
  generic (0,0 480×320)
    generic (12,12 456×28)
      textInput "Title" focused (12,12 120×28)
      button "Add" disabled (140,12 64×28)
    text "⁨2⁩ books" (12,48 456×18)
```

<!-- quote: samples/10-tests/tests/reading.test.byn -->
```bayan
ui.expectWindow(to: .tree("testdata/two-books.txt"))
```

The first run fails, as there is no file yet. It writes what it found to `tmp/ui-failures/two-books.txt-actual`: read
it, and when it is right copy it to `testdata/two-books.txt`. From then on a change you didn't mean shows up as a line
that differs. Keep a few of these, for layouts that matter: each change you do mean has to be copied again.

To see the tree while you write a test: `print(el.treeText(ui.tree().span))`.

## Random use

People do things in an order you didn't think of. `UiFuzz` takes a list of steps, runs them, and after each one checks
rules that hold for every app: at most one control has the focus, it isn't disabled, and every control has a name. You
add rules of your own:

<!-- quote: samples/10-tests/tests/reading.test.byn -->
```bayan
/// "" when the count says how many books there are; else what is wrong.
string holds(ref UiSession ui) uses alloc {
    let books = ui.nodes(el.role(.checkbox)).length
    let count = ui.node(el.role(.text).saying("reading:book-count")).name
    return count.contains($"{books}") ? "" : $"{books} books, but the label says {count}"
}
```

<!-- quote: samples/10-tests/tests/reading.test.byn -->
```bayan
test "random use keeps the count right" {
    for seed in 1..6 {
        let steps = someSteps(u32(seed), for: 60)
        let run = UiFuzz.run(start(), by: (ref p) => reading.run(ref p), for: steps.span, as: (ref ui) => holds(ref ui))
        continue if !run.hasFailure()
        let few = UiFuzz.shrink(
            start(),
            by: (ref p) => reading.run(ref p),
            for: steps.span,
            to: run.failure,
            as: (ref ui) => holds(ref ui),
        )
        panic($"seed {seed}: {UiSteps.script(few.span)}\n{run.report}")
    }
}
```

`someSteps` draws typing, keys and clicks from a seed, so a failure comes again with the same seed. `shrink` finds the
fewest steps that still fail.

This is not for show. While this guide was written, the test above failed with

```text
seed 1: tab,text:6162,click:role=button.nth=0
  rule:    a disabled element has the focus
  found:   button "Add"
```

Type, click *Add*: the field is emptied, *Add* is disabled, and it still has the focus. That is the fault chapter 3
warns about, and nobody had seen it. The `c.focus(title)` in `act` is the fix.

## When a test fails

The report says which step, what was wanted, what was there, and ends with a `replay:` line. That is a script for
`bayan run -- --fake-host "…"`, or, on a Mac, for watching it in a window: `bayan run -- --ui-script "…"`.

Next: [Accessibility checklist](11-accessibility.md)
