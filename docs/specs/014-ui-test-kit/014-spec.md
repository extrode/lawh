# 014 — kit.ui.test: one way to write UI tests
Status: draft for owner and Neon review (2026-12-17)
Created: 2026-12-17

Inputs:
- Brief `docs/architecture/011-ui-test-api-brief.md`: today's six ways to test a UI and what hurts.
- Neon's proposal `docs/architecture/012-ui-test-api-proposal.md`, and its review
  `docs/architecture/013-ui-test-api-review.md`.
- Owner decisions 2026-12-17:
  - the session start is variant B, one call that starts the app and runs the body;
  - the call shape is the review's "after" example;
  - headless comes first, and headless tests **do not replace** real-window UI tests;
  - replace `By` with a name that reads cleanly (open question Q1).
- Probes on Bayān 0.5.5 and 0.5.6 in `tmp/session-1217/fiber/` (`tests/live.test.byn`, `tests/api.test.byn`). Every
  0.5.x fact below was compiled there, not read from the language spec.

## Problem
A Lawh UI test today is one of six things:
- a `UiTest.fake` script string with hex text;
- a hand search of `published` nodes;
- an 80-line driver program with a shell wrapper;
- a `ui-check` line;
- a golden image;
- a fuzz loop with its own event format.

A test can't act, look and act again. It runs the whole script and then inspects the end, so it re-runs the app to see
a midpoint (`glRun("tab")`, then `glRun("tab,cmd-2,…")`) and pads with guessed waits (`glWaits(8)`). Failures print a
boolean, not what was on screen. Midad and Dalil copy the helpers.

## Goals
- G1. One API for Lawh, Midad, Dalil and any app on Lawh. A test reads as what a user does and sees, one line each.
- G2. The test drives the app's real entry point (`gallery.run(ref p, …)`, Midad's `run`). There is no test-only app
  shape, no app table and no `IApp`.
- G3. Act, check, act again, in one run. Checks wait for the app deterministically; no test sleeps or guesses waits.
- G4. A failure says which step failed, what was sought, what was there, the nearest elements, and the replay line.
- G5. Every test can print its replay script (the existing comma-separated words). Fuzzers and shrinkers use the same
  steps.
- G6. Runs on Bayān 0.5.6 with no new language feature.

## Non-goals
- **Replacing real-window tests.** Headless runs the app on the fake platform: no AppKit, fake shaping (one glyph per
  UTF-8 character, advance 10), the software raster, and a scripted clock. These stay as they are:
  - `ui-check` (22 scripts on the real window);
  - `look-check`;
  - the driver checks;
  - `native-check`;
  - the Midad window fuzz.

  They test what headless cannot: real fonts and pixels, the OS input method, dead keys, native panels and the
  accessibility tree as VoiceOver reads it. The native backend of this API (phase 2, below) makes them easier to write.
  It does not retire them, and no headless test is evidence that the real window behaves.
- The out-of-process driver protocol (spec 007) is unchanged.
- No fluent chains. Without `ref` returns, a chain on a live session cannot compile.

## The API
Module `lawh.kit.ui.test`. All examples below use real Lawh names; `The` is the placeholder for Q1.

### Start: `UiTest.live`
```bayan
test "ui-gallery T2: cmd-2 shows the Arabic texts right to left and keeps the focus" {
    let source = GallerySource { arabic: glArabic() }
    UiTest.live(UiStart { width: 900.0, height: 640.0 }, by: (ref p) => gallery.run(ref p, from: source), for: (ref ui) => {
        ui.press("tab")
        let focused = ui.node(The.focused())
        assert focused.key == 4294967300

        ui.press("cmd-2")
        ui.expect(The.id("heading"), to: .named("كل عناصر التحكم"))
        ui.expect(The.id("heading"), to: .rightEdge(888.0))
        ui.expect(The.id("button-press"), to: .named("اضغطني"))
        ui.expect(The.key(focused.key), to: .focused(true))
    })
}
```

`live` makes a platform of the new `live` backend at the start size and opens its session. It then:
1. starts the `by:` lambda (the app's own `run`) in a fiber;
2. runs the `for:` body with the session;
3. sends `quit` when the body ends.

A failing `assert` in the body fails the test and does not hang it (probed).

`UiStart` holds what the app sees at launch:
- `width` and `height`;
- `languages` (default `["en"]`);
- `settings` (`PlatformSettings`, default the fake's);
- `ticks`, the auto-wait budget (default 30 frames of 16 ms).

It is a struct so the list can grow without changing every call. Bayān 0.5.x allows only particles as labels, so
named parameters can't do this job.

Limits of 0.5.x the shape works within:
- Lambda parameters are names, written `(ref p)` / `(ref ui)` with the parentheses.
- A lambda reads outer `let`s but cannot capture a `var` (BYN2821). Results the test needs are asserted inside the
  body.

### Find: `The`
`Target` is a plain value. Its builders read as the element a user would name:

| Call | Finds |
|---|---|
| `The.button("Save")`, `.checkbox("Wrap")`, `.textField("Name")`, `.textArea("Notes")`, `.label("Ready")`, `.list("Files")`, `.row("notes.txt")`, `.menuItem("Copy")` | role and accessible name |
| `The.role("slider").named("Volume")` | any role, then a name |
| `The.text("Hello")` | any element whose name or value is that text |
| `The.id("heading")` | `testId` |
| `The.key(4294967300)` | the node key a test read earlier |
| `The.focused()` | whichever element has focus |
| `The.point(150.0, by: 80.0)` | a point, for canvases with no element |

Refinements return a new value: `.inside(The.row("notes.txt"))`, `.nth(1)`, `.named("Delete")`.

A target resolves on the latest published tree when it is used, never earlier. An action or `node` needs exactly one
match after `nth`. None is `notFound`, and two or more is `ambiguous`. Both fail with the nearest elements listed.

### Act
```bayan
ui.press("cmd-shift-z")              // a chord in the script's words: cmd ctrl alt shift, then a key name or character
ui.type("مرحبا 👋")                   // text, any script; recorded as `text:<hex>`
ui.click(The.button("Save"))         // at the element's centre
ui.click(The.row("a.txt"), as: "shift")       // modifiers for the click
ui.doubleClick(The.row("a.txt"))
ui.rightClick(The.row("a.txt"))
ui.drag(The.point(60.0, by: 80.0), to: The.point(300.0, by: 90.0))
ui.scroll(The.list("Files"), by: -120.0)
ui.fill(The.textField("Name"), to: "Aisha")   // focus, select all, type
ui.resize(1200.0, by: 500.0)
ui.focusWindow(false)
ui.requestClose()
ui.replyAlert(1)
ui.replyFile("/tmp/a.txt")                    // or ui.cancelFile()
ui.mark("か")                                 // input method: marked text
ui.commit("漢")                               // unmark and insert
ui.wait(48)                                    // advance the fake clock 48 ms, in 16 ms frames (animations, debounce)
ui.run(step)                                   // a `UiStep` value (fuzzers, replays)
```

**Keys are strings, on purpose.** The proposal had a `Key` union and `Mods`. On 0.5.x:
- static properties don't resolve (`Mods.cmd` is BYN2003);
- enums can't have instance members (BYN1091);
- `and` and `checked` are reserved.

What compiles is `by: Mods { cmd: true, shift: true }`, which is longer than the thing it names.

A chord string is the notation users, menus and Playwright (`press("Control+Z")`) already use, and it is the
replay word itself. The cost is that a typo is found at run time instead of compile time. That cost is small here: the
string is checked the moment `press` runs, before anything is sent, and the failure names the bad word and the nearest
valid one. A headless test runs in milliseconds.

Each action:
1. resolves its target (if any);
2. sends one or more script words to the app;
3. returns when the app has handled them and is waiting for input again.

The app's next call to `next()` is the "handled" signal, so the session never polls or sleeps.

### Check
```bayan
ui.expect(The.checkbox("Wrap"), to: .ticked(true))
ui.expect(The.id("heading"), to: .named("كل عناصر التحكم"))
ui.expect(The.textField("Name"), to: .value("Aisha"))
ui.expect(The.textArea("Notes"), to: .selection(3, until: 7))
ui.expect(The.button("Save"), to: .enabled(false))
ui.expect(The.row("a.txt"), to: .count(1))
ui.expect(The.id("heading"), to: .rightEdge(888.0))   // also .leftEdge .top .bottom .size .frame, 0.5 pt tolerance
ui.expect(The.button("Save"), to: .gone)
ui.expectWindow(to: .title("notes.txt — Midad"))
ui.expectWindow(to: .edited(true))
ui.expectWindow(to: .alert("Save changes"))           // an alert is showing whose text contains this
ui.expectWindow(to: .pointer("ibeam"))
ui.expectWindow(to: .golden("testdata/ui/gallery-ar.png"))
```

`UiExpect` and `UiWindowExpect` are unions; the `.member(…)` shorthand compiles (probed).

**Auto-wait:** when a check is false, the session sends `wait:16` and checks again, up to `UiStart.ticks` frames.
Time is the fake clock, so a check that holds after 3 frames holds after 3 frames on every run.

### Look
```bayan
let n = ui.node(The.focused())           // one PlatformAxNode, or fail as for an action
let rows = ui.nodes(The.role("row"))     // List<PlatformAxNode>, may be empty
let frame = ui.frame()                   // the last presented UiFrame (fills, glyphs, caret) for glyph-level checks
let calls = ui.calls()                   // the platform calls since the start (title, edited, alerts, pointer)
let script = ui.script()                 // the replay line of every step so far
```

### Fail
Every failure goes through one formatter and ends the test with `panic`, so it reads like `assert`:

```text
ui-gallery T2 — not found at step 3
  step:    ui.click(The.button("Save Changes"))
  sought:  role button, name "Save Changes"
  found:   none in 14 elements; nearest:
    button "Save"        id btn-save     (740,540 96×28)
    button "Don't Save"  id btn-discard  (624,540 108×28)
  replay:  tab,text:68656c6c6f
```

The kinds are `notFound`, `ambiguous`, `timeout` (the expected and the last actual value, after N frames),
`badChord`, `appExited` (the app's loop returned early) and `goldenMismatch` (the diff box and the paths of the
expected, actual and diff images under `tmp/ui-failures/`). `ui.fail(reason)` raises the same report from a test's
own check.

Fuzzers want to keep going. They use `ui.tryRun(step)` and `ui.tryExpect(...)`, which `fail UiFailure` instead of
panicking.

### Steps, replay, fuzz
`UiStep` is a union of every action (`press(string)`, `text(string)`, `click(Target, string mods)`, …). Every action
records one.

- `UiStep.script(steps)` gives the replay line.
- `UiStep.parse(line)` reads one back.

So a fuzzer generates `List<UiStep>`, runs it with `ui.run`, and on failure shrinks it by re-running fresh sessions.
It prints the shrunk line for `--ui-script`.

## The headless backend: `Backend.live`
`Platform` has a `stdio` backend: `readEvent` emits `next` and reads one event line per call, and calls go to stdout.
`live` is the same loop over two channels:
- `readEvent` publishes the turn's report and then waits on the step channel.
- `emit` appends to the call log, as on the fake.

The report holds the published tree, the calls since the last report and the presented frame. In every other respect
it is the fake: fake shaping, the software raster, the scripted clock, `PlatformSettings`.

So a headless live test and a `UiTest.fake` test with the same script see the same frames. That is tested (A4).

## Phase 2 and later (not in this spec)
- Native: `live` on `NativePlatform`. `next()` takes a queued step if there is one and otherwise pumps AppKit, as the
  driven window does now. Same tests, real window: `UiStart.backend = .native`, or `LAWH_UI_BACKEND=native` for the
  whole run. It needs a `needs` field on `UiStart` and a skip (Bayān ask `Test.skip`, 2026-12-17).
- Out-of-process: the spec 007 client behind the same `ui` calls.
- Stored closures (Bayān ask 2026-12-17) would allow `Fuzz.window(...)`. `ref` returns add nothing this needs.

## Migration
1. Build `kit.ui.test` and `Backend.live`. Change no existing test.
2. Port `tests/ui-gallery.test.byn` and the checkbox driver scene as the proof (A2, A3). Their `gl*` helpers go.
3. Port the other `UiTest.fake` suites that inspect state midway, file by file. Plumbing tests of the platform and
   driver stay as they are.
4. Document it in `010-using-lawh.md` as the way apps test. Tell Midad and Dalil on the board.

## Acceptance
- A1. `kit.ui.test` and `Backend.live` exist, and `bayan test` passes on the pinned Bayān.
- A2. `ui-gallery` T2 reads as in "Start" above and passes. Breaking it, by deleting the cmd-2 handler, fails with a
  `timeout` report naming step 2, the expected and actual names, and the replay line.
- A3. The checkbox scene: click ticks Wrap, Space unticks it. The test is 6 lines in the body and replaces nothing in
  the native driver check.
- A4. Parity: for 10 scripts from the gallery suite, the frames of a live run equal `UiTest.frames` of a fake run.
- A5. Each failure kind has a test that triggers it and compares the report text.
- A6. A 200-seed × 100-step headless fuzz of the gallery runs through `ui.run`, shrinks a planted failure to at most 3
  steps, and prints a line `--ui-script` replays to the same failure.
- A7. No headless test is cited as covering a real-window behaviour. The native checks listed under Non-goals still
  run in `scripts/` and pass.

## Open questions
- Q1. The name of the finder (`By` today). Candidates: `The`, `Find`, `Element`, `Ui`. Note that `Ui` is taken by
  `kit.ui.control.Ui`. Owner's pick.
- Q2. `UiStart.ticks` default: 30 frames (half a second of fake time)?
- Q3. Should `press` also take the old hex `text:` form, or only chords? Proposed: only chords. Text goes through
  `type`.
