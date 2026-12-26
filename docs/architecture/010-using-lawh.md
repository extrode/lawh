# 010 — Using Lawh from another package

How an app outside this repo (Midad first) builds on Lawh. The worked example is `demo/hello/`, which is built the
same way an outside app is; `scripts/demo-check.sh` builds it and diffs its fake-host run with
`testdata/demo/hello.txt`, so this page cannot drift from what compiles.

## The dependency

Lawh is a `.lib` package named `local/lawh`. An app names it in `deps` with a path relative to its own `package.byn`
(Bayān 0.5.5 or later, spec §19.2):

```csharp
deps: [Dep { name: "local/lawh", path: "../lawh" }],
```

`rev: "<tag or full sha>"` pins the checkout; the build then refuses a Lawh tree at another commit. Pin a release
tag (`rev: "v0.1.0"`) unless you need a dev commit. Lawh's `tests/` and `*.test.byn` are never compiled into the app.

Lawh builds against one Bayān (see `scripts/install-bayan.sh`, currently 0.5.6). An app on an older Bayān cannot use
it: 0.5.5 refuses the name-before-type local forms (BYN1043), so run `bayan format --input-forms <dir>` over `src` and
`tests` once when moving up.

## Imports

Every Lawh module is imported under the prefix `lawh`: inside Lawh the module is `kit.ui.control`, outside it is
`lawh.kit.ui.control`. `public` is the only barrier. The modules an app uses:

| Import | Gives |
|---|---|
| `lawh.kit.platform` | `Platform`, `PlatformEvent`, `PlatformOptions` (the `--size`, `--title`, `--ui-script`, `--snapshot` flags) |
| `lawh.kit.platform.macos` | `NativePlatform.open(ref options)`: the AppKit window |
| `lawh.kit.ui.control` | `Ui`: controls (`button`, `textField`, `textArea`, `list`, `scrollView`, `splitView`, `overlay`, …), `handle`, `frame` |
| `lawh.kit.ui.node` | `NodeId`, the handle every control call returns |
| `lawh.kit.ui.access` | `Access.key(node)`: the `source` a control event carries |
| `lawh.kit.ui.render.contract` | `GlyphSource.synthetic()` for `Ui.makeDefault` |
| `lawh.kit.locale` | `Text` (`Text.verbatim(s)` or a catalog message), `Catalogs`, locale switching |
| `lawh.kit.ui.run` | `UiLoop` (budget and hang watchdog, 009), tasks off the UI thread |
| `lawh.kit.ui.testkit`, `lawh.kit.ui.testkit.el` | `UiTest.live`, `UiSession`, `UiFuzz`, `UiTest.fake`, the `el` finder (preview; see "Testing your app") |
| `lawh.kit.ui.text`, `lawh.kit.ui.edit` | Text shaping, BiDi and editing commands without the control layer (what Midad uses today) |

## The loop

An app owns its loop. One turn: take an event, give it to `ui.handle`, act on the `control` events it posts, draw.

```csharp
var ui = Ui.makeDefault(by: GlyphSource.synthetic())
let field = ui.textField(Text.verbatim("Name"), to: ui.root, text: "world")
var loop = UiLoop.make()
while true {
    loop.endTurn()
    let e = loop.next(ref p, busy: false)
    break if e.kind == .quit
    let _ = ui.handle(e, to: ref p)
    if e.kind == .control && e.key == "submit" && e.source == Access.key(field) {
        // ui.text(field) is what the field holds
    }
    loop.frame()
    ui.frame(to: ref p)
}
loop.flush(ref p)
```

Control events (`press`, `change`, `submit`, …) are posted to the same queue as OS events, so they come back through
`next` on a later turn. Work that waits on the OS or grows with the data goes to a task (`kit.ui.run`), never into the
loop (009, laws L031 to L033).

## Documents: title, edited mark, unsaved changes, files

A document app (Midad) uses five `Platform` calls. Each one is recorded as a call. Each answer arrives later as an
event, so the loop never waits on the user:

| Call | Shows | Answer |
|---|---|---|
| `p.setTitle("notes.txt — Midad")` | The window's title | — |
| `p.setEdited(on: true)` | The dot in the close button (unsaved changes) | — |
| `p.wantCloseRequests(on: true)` | Close and quit ask first | `closeRequest`, `quitRequest` events |
| `p.alert(message, as: detail, for: [save, dontSave, cancel])` | An alert with those buttons (first is the default; "Cancel" also takes Escape) | One `alertReply`, `x` the button index |
| `p.chooseFile(save: false)` / `p.chooseFile(save: true, as: "Untitled.txt")` | The system open or save panel | One `fileChosen`, `text` the path, "" when cancelled |

The close flow: on `closeRequest` with unsaved changes, call `alert`. On `alertReply` 0 save, then `closeWindow`; on 1
call `closeWindow` at once; on 2 do nothing. The button words come from the app's catalog, in the user's language.

On macOS the alert and the panels run app-modal (`runModal`; a sheet needs an Objective-C block, which Bayān cannot
make yet). While one is open the window does not redraw, and the hang watchdog waits. A driven window
(`--ui-script`) shows neither. A fake, scripted or driven run gives the answers from its script: `alert:<n>`,
`file:<hex path>` and `file:cancel`, or the event lines `alert-reply <n>`, `file-chosen <hex>` and `file-chosen`.

## Drawing once per batch

An app that draws after every event falls behind on a drag or a fast scroll, because the OS queues many moves between
two frames. Handle the event, mark the view dirty, and draw only when `p.hasQueued()` is false. Fake and scripted runs
report their script lines as not queued, so per-event frames and goldens stay as they were.

## Lists

`ui.list(to:, by:)` rows come from `IRows` through `uiFrame`. A list posts control events from its node: `select`
(`x` the focused row, `y` the anchor) and `open` (`x` the row): Return on the focused row, or a double click
(`clicks` 2, no Shift) on a row. Return no longer reaches the app as a key while a row is focused; with none focused it
still does. The app drives a list with `ui.focusRow(list, at:)` (focuses the list, selects the row, scrolls the least
that shows it; the focused row's node is the focused one in the accessibility tree), `ui.scrollRows(list, to:)` and
the getters `activeRow(list)`, `topRow(list)`, `scrollOffset(list)`. The setters post nothing and hold the scroll to
the range of the last layout, so call them after the frame that sized the list.

## Choosing a control

By what the user has to do. Each comes from the control's first requirement in spec 020 (`docs/specs/020-complete-controls/`);
`v` is a `View`.

**One of a few**

| Use | When | Not when |
| --- | --- | --- |
| `v.choice(…, as: .segments)` | 2 to 5 short, close choices that act at once: a view, an alignment | more than 7, or long words: a popup |
| `v.choice(…, as: .radios)` | 2 to 5 choices with longer words, in a form or sheet | on or off: a checkbox or toggle |
| `v.choice(…, as: .popup)` | 4 to about 15 choices, or little room | all should be seen at once: radios; another answer may be typed: a combo box; items do things: a menu button |
| `v.choice(…, as: .tabs)` | up to 6 panes of one window part; show the picked one with `setShown` | the user opens and closes them: document tabs |

**On or off**

| Use | When | Not when |
| --- | --- | --- |
| `v.toggle` | a setting that acts at once, beside its label in a settings row (R34) | a form sent as a whole, or many options in a column: a checkbox |
| `v.check` | an option in a form | it acts at once in a settings row: a toggle |
| `v.choices` | a few that go together, each on or off by itself: Bold, Italic, Underline (R31) | choices in a form: checkboxes |

**A number, a date, a time**

| Use | When | Not when |
| --- | --- | --- |
| `v.slider` | its place in a range matters more than its digits: zoom, volume (R40) | the user has a number in mind: a number field; for a wide range, put one beside it |
| `v.number` | a number that is typed, with arrows to step it (R49) | a number that is a name, as a port or a postcode: a plain field |
| `v.level` | a value that is only shown: room on a disk | how far a job has come: a progress bar |
| `v.date` | a day the user knows (R62) | "in the last week": a popup of words |
| `v.calendar` | a day picked by its weekday, the month always in sight (R62) | room is short: a date field, whose popup it is |
| `v.time` | hours and minutes; a moment is a date and a time side by side, and its time zone is the app's (R62) | |

**Text**

| Use | When | Not when |
| --- | --- | --- |
| `v.search` | to filter or find (R55) | anything else that is typed: a field |
| `v.combo` | text with a list of likely answers where another is fine: a font, a size (R59) | only the items count: a popup |

**Commands, and what opens**

| Use | When | Not when |
| --- | --- | --- |
| `v.menuButton` | a set of commands under words that don't change with what is picked (R30) | the words show the choice: a popup |
| `v.beginSheet` | a short task tied to the window: name a thing, set an export (R70) | a warning or one question: `Platform.alert` |
| `v.beginPopover` | something used beside the document, which stays usable (R14) | always in use: a pane |
| `v.beginDisclosure` | what is seldom needed, under a title: "Advanced" (R76) | one of several panes: tabs; a list's levels: the grid's tree rows |
| `v.tabs` | documents the user opens, moves and closes (R78) | panes of one window: `v.choice(…, as: .tabs)` |

`examples/rename-sheet/` uses segments, radios, a popup, a number field and a sheet; `examples/settings/` toggles, segments
and a search field.

## Testing your app

**Preview.** The UI test kit (`lawh.kit.ui.testkit`, `lawh.kit.ui.testkit.el`) is new in v0.1.0 and its API may change
in 0.2.0. It is headless only: it drives your `run` on a fake platform, not a real window.

### Write a test

Import the kit, the finder and your own `run` module. The examples are copied from `tests/ui-gallery.test.byn` and
`tests/ui-checkbox.test.byn` (inside Lawh the prefix is `kit.`, in your package it is `lawh.kit.`):

```bayan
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
        assert ui.script() == "click:200x10,text:20"
    })
}
```

`UiTest.live(start, by: app, for: body)` runs `app` (your `run(ref Platform p)`) on a headless platform and gives
`body` a `UiSession`. It sends `quit` when the body ends. `UiStart` has `width`, `height`, `languages` (default
`["en"]`), `settings`, `ticks` (auto-wait frames, 30), `name` (first words of a failure report) and `hangMs` (5000).
A lambda cannot assign a captured `var`, so assert inside the body.

**Find** with `el`: `el.button("Save")`, `el.checkbox`, `el.textField`, `el.label`, `el.list`, `el.row`,
`el.menuItem`, `el.role(.slider).named("Volume")`, `el.text("Hello")`, `el.id("heading")` (the test id),
`el.key(k)`, `el.focused()`, `el.point(150.0, by: 80.0)`. Refine with `.inside(target)`, `.nth(1)` (from 0) and
`.named(…)`. A target resolves on the latest tree when used. No match is `notFound`; two or more is `ambiguous`.

**Act:** `ui.press("shift-cmd-z")` (chord words), `ui.type("مرحبا")`, `ui.click(t)`, `ui.click(t, as: "shift")`,
`ui.doubleClick(t)`, `ui.rightClick(t)`, `ui.drag(a, to: b)`, `ui.scrollDown(t, by: 120)` (also `scrollUp`,
`scrollLeft`, `scrollRight`), `ui.fill(t, to: "Aisha")`, `ui.resize(1200.0, by: 500.0)`,
`ui.focusWindow(focused: false)`, `ui.requestClose()`, `ui.replyAlert(1)`, `ui.replyFile(path)`, `ui.cancelFile()`,
`ui.mark(text)`, `ui.commit(text)`, `ui.wait(48)` (fake milliseconds, in 16 ms frames). A bad chord fails at once
and names the nearest valid word.

**Check:** `ui.expect(target, to: check)` with `check` one of `.named(s)`, `.value(s)`, `.ticked(b)`, `.mixed`,
`.enabled(b)`, `.focused(b)`, `.selected(b)`, `.expanded(b)`, `.selection(start, stop)`, `.range(f)`, `.count(n)`,
`.gone`, `.leftEdge(x)`, `.rightEdge(x)`, `.top(y)`, `.bottom(y)`, `.size(w, h)`, `.frame(x, y, w, h)`. Actions and
checks wait: a target or check that is not true yet is retried for up to `ticks` frames of fake time. Add
`now: true` to check the action's own frame without ticking. `ui.tryExpect(…)` is the same but `fails UiFailure`
instead of ending the test (for loops that keep going; see `glExpect` in `tests/ui-gallery.test.byn`).

**Look** (never waits): `ui.node(target)` (one `PlatformAxNode`), `ui.nodes(target)` (a list, maybe empty),
`ui.frame()` (the last presented frame: fills, glyph runs, caret), `ui.tree()` (the whole published tree),
`ui.calls()` (title, edited mark, alerts), `ui.script()` (the replay line so far).

### A failure report

A failing step ends the test with a report. This one is copied from "ui-gallery T2, broken":

```text
ui-gallery T2 — timeout at step 3
  step:    ui.expect(el.id("heading"), to: .named("كل عناصر التحكم"))
  sought:  id heading
  expected: name "كل عناصر التحكم"
  actual:  name "Every control" after 30 frames
  replay:  tab,cmd-2,wait:16,wait:16,…
```

The first line is `<UiStart.name> — <kind> at step <n>` (step 0 is the start). The kinds:

| Kind | Meaning |
|---|---|
| `notFound`, `ambiguous` | a target matched none or several (nearest or all matches are listed) |
| `timeout` | an `expect` was still false after the frames |
| `badChord` | `press` or a click modifier is not a chord |
| `appExited` | your `run` returned before it handled the step |
| `appHung` | the app took posted events or wakes past `hangMs` of CPU time without asking for input |
| `overBudget`, `hang` | a `budget` or `hang` line from the loop watchdog (decision 005) showed in the app's calls |
| `goldenMismatch` | `ui.expectWindow(to: .golden(path))` differed; expected, actual and diff PNGs go to `tmp/ui-failures/` |

The `replay:` line is every step the session sent, as script words. Run it in a real window:

```
./myapp --size 400x200 --ui-script "click:200x10,text:20"
```

or headless with `UiTest.fake("click:200x10,text:20", at: 400.0, by: 200.0)`. A click on an element is written as
the point it hit.

### Fuzz it headless

`UiStep` is a union with one case per action (`.press(chord)`, `.text(s)`, `.click(target, mods)`, `.wait(ms)`,
`.resize(w, h)`, `.focusWindow(on)`, `.scroll`, `.drag`, …). `ui.run(step)` runs one, `ui.tryRun(step)` fails instead
of ending the test, and `ui.tape()` lists those run. `UiSteps.script(steps)` writes a list as one line and
`UiSteps.parse(line)` reads it back (null on a word that is no step).

`UiFuzz.run(start, by: app, for: steps, as: check)` runs the steps in a fresh session and calls `check(ref ui)` after
each one. `check` returns a `tryExpect` report or `""`; use `now: true` in it. It gives a `UiFuzzRun` with `report`,
`failure`, `replay`, `steps` and `hasFailure()`. A step whose target finds nothing is skipped; any other failure ends
the run. `UiFuzz.shrink(start, by: app, for: steps, to: run.failure, as: check)` drops steps until the shortest
list that fails the same way is left. Copied from `tests/ui-fuzz.test.byn` (`gfFuzz`):

```bayan
let r = UiFuzz.run(gfStart(), by: (ref p) => gfGallery(ref p), for: steps.span, as: (ref ui) => gfHolds(ref ui))
if r.hasFailure() {
    let few = UiFuzz.shrink(gfStart(), by: (ref p) => gfGallery(ref p), for: steps.span, to: r.failure,
                            as: (ref ui) => gfHolds(ref ui))
    let again = UiFuzz.run(gfStart(), by: (ref p) => gfGallery(ref p), for: few.span, as: (ref ui) => gfHolds(ref ui))
    print($"replay: --size 900x640 --ui-script {again.replay}")
}
```

Generate the steps from a seed (the test uses `EditRng.seeded(seed)`) so a failing seed can be rerun. Set
`UiStart.ticks` low (2) in fuzz runs: the app's per-frame memory is not freed between runs. Print `again.replay`,
not `UiSteps.script(few)`: the session's line holds the point a click hit, which `--ui-script` can read.

### The fake platform

`UiTest.fake(script, at: w, by: h)` is the platform without a session: it runs the script words you give it. Pass
it to `run`, then read `p.published` (the accessibility tree) or the printed calls (`shape`, `rrect`, glyph runs,
`present`) and diff them against a golden. Use it for a fixed script and for replaying a report's `replay:` line. A
bad script word panics with the list of valid ones; plain Return is `text:0a`. `closeRequest` and `quitRequest`
have no script word: give `Platform.fake(["close-request", …])` the event lines.

## Known gaps

- `Conventions.running()` is `.mac` on every OS (no `comptime if Target.os` in Lawh yet).
- The only native backend is macOS; elsewhere use the fake platform.
- A build of an app shows Lawh's BYN5014 grammar warnings (words such as `overlay`, `ring`, `dialog`); they are
  warnings in Lawh's own files and do not fail the build.

## Moving Midad from the vendored copy

Midad copies five Lawh modules into `src/kit/` with `scripts/vendor-lawh.sh`. To use the path dependency instead,
tried on a scratch copy of Midad dev on 2026-12-16 with Bayān 0.5.5:

1. `bayan format --input-forms src` and `… tests` (BYN1043 on 0.5.5).
2. Delete `src/kit/` and `scripts/vendor-lawh.sh`.
3. Rewrite `import kit.` to `import lawh.kit.` in `src/` and `tests/`.
4. Add the `deps` line above.

`src/app/main.byn` then builds and 363 of 364 tests pass. The one failure, "window fuzz: 200 seeds of 300 events",
goes over 0.5.5's default 4 GB test memory limit. It fails the same way with the vendored copy, so the cause is the
new limit, not the dependency. It needs `memoryLimit` in Midad's `package.byn` or a smaller test.
