# 014 — UI tests: one way to write them
Status: approved (owner, 2026-12-17); plan `014-plan.md`, tasks `014-tasks.md`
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
- Neon review of revision 1 (2026-12-17): four blockers and three should-fix items, all taken (see "Revision 2").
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
Modules `kit.ui.testkit` (`UiTest.live`, `UiSession`, `UiStart`, `UiExpect`, `UiStep`, beside today's `UiTest.fake`) and `kit.ui.testkit.el` (the finder). `test` is a keyword, so a module can't be named `test` (BYN1001, probed); a nested module `kit.ui.testkit.el` imports as `el` (probed). All examples below use real Lawh names; The finder is the module `el` (Q1): `el.button("Save")`.

### Start: `UiTest.live`
```bayan
test "ui-gallery T2: cmd-2 shows the Arabic texts right to left and keeps the focus" {
    let source = GallerySource { arabic: glArabic() }
    UiTest.live(UiStart { width: 900.0, height: 640.0 }, by: (ref p) => gallery.run(ref p, from: source), for: (ref ui) => {
        ui.press("tab")
        let focused = ui.node(el.focused())
        assert focused.key == 4294967300

        ui.press("cmd-2")
        ui.expect(el.id("heading"), to: .named("كل عناصر التحكم"))
        ui.expect(el.id("heading"), to: .rightEdge(888.0))
        ui.expect(el.id("button-press"), to: .named("اضغطني"))
        ui.expect(el.key(focused.key), to: .focused(true))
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
- `ticks`, the auto-wait budget (default 30 frames of 16 ms);
- `name`, the first words of a failure report (default `UiTest`), since a test can't read its own name.

It is a struct so the list can grow without changing every call. Bayān 0.5.x allows only particles as labels, so
named parameters can't do this job.

Limits of 0.5.x the shape works within:
- Lambda parameters are names, written `(ref p)` / `(ref ui)` with the parentheses.
- A lambda reads outer `let`s but cannot capture a `var` (BYN2821). Results the test needs are asserted inside the
  body.

### Find: `el`
`Target` is a plain value. Its builders read as the element a user would name:

| Call | Finds |
|---|---|
| `el.button("Save")`, `.checkbox("Wrap")`, `.textField("Name")`, `.label("Ready")`, `.list("Files")`, `.row("notes.txt")`, `.menuItem("Copy")` | role and accessible name |
| `el.role(.slider).named("Volume")` | any kit `Role`, then a name |
| `el.text("Hello")` | any element whose name or value is that text |
| `el.id("heading")` | `testId` |
| `el.key(4294967300)` | the node key a test read earlier |
| `el.focused()` | whichever element has focus |
| `el.point(150.0, by: 80.0)` | a point, for canvases with no element |

Refinements return a new value: `.inside(el.row("notes.txt"))`, `.nth(1)`, `.named("Delete")`. `nth` counts from 0
(`.nth(1)` is the second match). `inside` takes up to three enclosing levels (`a.inside(b.inside(c.inside(d)))`); a
fourth panics. That keeps `Target` a plain value: a `List` or `Arc` field would make it unique (BYN2780).

Roles are the kit's `Role` enum (`src/kit/ui/node/ax.byn`), never AX strings. A target matches a published node
when the node's `role` and `subrole` equal `MacRole.of(role)`, the one mapping table the window already uses
(`.button` is `AXButton`, `.toggle` is `AXCheckBox` + `AXSwitch`, `.label` is `.text`, `AXStaticText`). A text field
and a text area are both `.textInput` (`AXTextField`), so `el.textField` finds either and the name tells them apart.
There is no `el.textArea`.

A target resolves on the latest published tree when it is used, never earlier. An action or `node` needs exactly one
match after `nth`. None is `notFound`, and two or more is `ambiguous`. `notFound` lists the nearest elements,
`ambiguous` every match. `Target.resolve(nodes)` gives indices into the tree (`UiFound.one(i64)`), not nodes: a node
returned out of a `ReadOnlySpan` parameter is read as a borrow of it (BYN3003).

### Act
```bayan
ui.press("shift-cmd-z")              // a chord in the script's words, `[ctrl-][alt-][shift-][cmd-]<key>`
ui.type("مرحبا 👋")                   // text, any script; recorded as `text:<hex>`
ui.click(el.button("Save"))         // at the element's centre
ui.click(el.row("a.txt"), as: "shift")       // modifiers for the click
ui.doubleClick(el.row("a.txt"))
ui.rightClick(el.row("a.txt"))
ui.drag(el.point(60.0, by: 80.0), to: el.point(300.0, by: 90.0))
ui.scrollDown(el.list("Files"), by: 120)     // points; also scrollUp, scrollLeft, scrollRight
ui.fill(el.textField("Name"), to: "Aisha")   // focus, select all, type
ui.resize(1200.0, by: 500.0)
ui.focusWindow(focused: false)                // a bool argument is labeled by its name (BYN2305)
ui.requestClose()                             // script word `close-request`
ui.replyAlert(1)
ui.replyFile("/tmp/a.txt")                    // or ui.cancelFile()
ui.mark("か")                                 // input method: marked text
ui.commit("漢")                               // unmark and insert; recorded as `text:<hex>`
ui.wait(48)                                    // advance the fake clock 48 ms, in 16 ms frames (animations, debounce)
ui.run(step)                                   // a `UiStep` value (fuzzers, replays); ui.tryRun(step) fails instead
```

**Keys are strings, on purpose.** The proposal had a `Key` union and `Mods`. On 0.5.x:
- static properties don't resolve (`Mods.cmd` is BYN2003);
- enums can't have instance members (BYN1091);
- `and` and `checked` are reserved.

What compiles is `by: Mods { cmd: true, shift: true }`, which is longer than the thing it names.

A chord string is the notation users, menus and Playwright (`press("Control+Z")`) already use, and it is the
replay word itself. The cost is that a typo is found at run time instead of compile time. That cost is small here: the
string is checked the moment `press` runs, before anything is sent, and the failure names the bad word and the nearest
valid one. A headless test runs in milliseconds. Modifiers in another order (`cmd-shift-z`) are put in the canonical
order (`shift-cmd-z`, `options.byn` line 16) before sending, so the order is never a test failure.

Each action:
1. resolves its target (if any);
2. sends one or more script words to the app;
3. returns when the app has handled them and is waiting for input again.

The handled signal is the app's next `readEvent`. `Platform.nextEvent` drains `posted` events and unseen `wakes`
before it calls `readEvent` (`platform.byn` ~973), so reaching it means the turn is over. A word that makes several
events (`click` is 2, `drag` 4, `options.byn` ~254–296) is sent one event per `readEvent`. The session waits for each
one, and if the channel closes on any of them that is `appExited`.

**Actions auto-wait too.** A target that does not resolve yet is retried like a check (below), so clicking a button
that appears a frame later works. `notFound` comes after the tick budget, not at once.

### Check
```bayan
ui.expect(el.checkbox("Wrap"), to: .ticked(true))
ui.expect(el.id("heading"), to: .named("كل عناصر التحكم"))
ui.expect(el.textField("Name"), to: .value("Aisha"))
ui.expect(el.textField("Notes"), to: .selection(3, 7))  // UTF-16 offsets, as PlatformAxNode.selStart/selEnd
ui.expect(el.role(.slider).named("Volume"), to: .range(0.4)) // rangeNow
ui.expect(el.checkbox("All"), to: .mixed)                   // tick == 2
ui.expect(el.row("src"), to: .expanded(true))
ui.expect(el.row("a.txt"), to: .selected(true))
ui.expect(el.button("Save"), to: .enabled(false))
ui.expect(el.row("a.txt"), to: .count(1))
ui.expect(el.id("heading"), to: .rightEdge(888.0))   // also .leftEdge .top .bottom .size .frame, 0.5 pt tolerance
ui.expect(el.button("Save"), to: .gone)
ui.expectWindow(to: .title("notes.txt — Midad"))
ui.expectWindow(to: .edited(true))
ui.expectWindow(to: .alert("Save changes"))           // an alert is showing whose text contains this
ui.expectWindow(to: .pointer("text"))                 // the platform's words: arrow text resizeLeftRight resizeUpDown hidden
ui.expectWindow(to: .golden("testdata/ui/gallery-ar.png"))
```

`UiExpect` and `UiWindowExpect` are unions; the `.member(…)` shorthand compiles (probed). Payload fields are
positional: a particle inside a union case does not parse (`.selection(3, until: 7)` is BYN1001, probed), and `end`
is reserved.

Window checks read `calls`: the last `title`, `edited` and `pointer` lines, and an `alert` line not yet answered by
`replyAlert`. `Platform` keeps no fields for them.

`.golden(path)` takes the last presented frame, drawn by `UiFrame.raster` at the window's size (the start size, then
each `resize`) scaled down by the least whole factor that fits 256 by 256, and compares it pixel for pixel with the PNG
at `path` (from the package root; the package has `capabilities: [.fs]`). It auto-waits like any check. A golden that
can't be read fails at once and writes the frame to `tmp/ui-failures/<name>-actual.png`: copied to `path`, it is the
golden.

**Auto-wait:** a check is tried first on the frame the action produced, with no tick. Only when it is false does the
session send ticks and check again, up to `UiStart.ticks` frames. Each tick carries the cumulative fake time
(`tick <seconds since start>`), which the session keeps, because `readEvent` only sleeps for a tick past the time
already waited (`platform.byn` ~1036) and `appendEvents` builds that sum from a script the live backend doesn't have.
Time is the fake clock, so a check that holds after 3 frames holds after 3 frames on every run.

Trade-off, stated in the docs: ticking advances tick-driven UI (a progress bar, a spinner). A check that must hold
on the action's own frame uses `ui.expect(…, now: true)`, which never ticks. Ticking a checkbox is synchronous and is
tested that way in A3. The gallery's locale switch is not: its texts land two 16 ms frames after `cmd-2` (measured in
T2), so A2 uses the auto-wait.

### Look
```bayan
let n = ui.node(el.focused())           // one PlatformAxNode now, or fail as for an action
let rows = ui.nodes(el.role(.row))      // List<PlatformAxNode>, may be empty
let frame = ui.frame()                   // the last presented UiFrame (fills, glyphs, caret) for glyph-level checks
let calls = ui.calls()                   // the platform calls since the start (title, edited, alerts, pointer)
let script = ui.script()                 // the replay line of every step so far
let tree = ui.tree()                     // the whole published tree, as a fake platform's `published` (T9)
```

Looks never wait: `node` and `nodes` read the latest report as it is. A noun can't take `ref this` (BYN5101), and a
look that ticks would change the app. To wait for an element, `expect` it first.

### Fail
Every failure goes through one formatter and ends the test with `panic`, so it reads like `assert`:

```text
ui-gallery T2 — not found at step 3
  step:    ui.click(el.button("Save Changes"))
  sought:  role button, name "Save Changes"
  found:   none in 14 elements; nearest:
    button "Save"        id btn-save     (740,540 96×28)
    button "Don't Save"  id btn-discard  (624,540 108×28)
  replay:  tab,text:68656c6c6f
```

`union error UiFailure` has one case per kind, each holding a `UiFault` (the test name, the step number, the step's
call, the detail lines and the replay line). `UiFailures.text` is the one formatter. The first line is
`<UiStart.name> — <kind> at step <n>`, step 0 being the start handshake. Then come `step:`, the kind's lines, and
`replay:`. The kinds and their lines:

| Kind | Raised by | Lines |
|---|---|---|
| `notFound` | an action's target, after the tick budget; `node` at once | `sought:`, `found:   none in N elements; nearest:` and up to three elements |
| `ambiguous` | the same, two or more matches | `sought:`, `found:   N elements; add …:` and each match |
| `timeout` | `expect`, `expectWindow` | `sought:` (element checks), `expected:`, `actual:  … after N frames` (or `on this frame` with `now: true`) |
| `badChord` | `press`, a click's modifier | `chord:` and, for a key chord, `nearest:` |
| `appExited` | any step whose events the app's loop returned before handling | `app:`, naming the last event line sent |
| `appHung` | posted events or wakes past `UiStart.hangMs` of CPU time with no `readEvent` (T8) | `app:` |
| `overBudget`, `hang` | a spec 013 `budget` or `hang` line in a report's calls, at every step, at the end and once more after the app returns | `report:` and the line |
| `goldenMismatch` | `expectWindow(to: .golden(…))` | `golden:`, `differ:` (count and box), `first:` (the first differing pixel's BGRA), then the paths of `expected:`, `actual:` and `diff:` images under `tmp/ui-failures/` |

The report of a golden that moved a box:

```text
ui-failure — golden mismatch at step 3
  step:    ui.expectWindow(to: .golden("testdata/ui/failure-toy.png"))
  golden:  testdata/ui/failure-toy.png, 64×48 pixels at scale 1
  differ:  128 pixels in (4,8 18×8) after 2 frames
  first:   (4,8): expected BGRA 204,102,51,255, actual 255,255,255,255
  expected: tmp/ui-failures/failure-toy-expected.png
  actual:  tmp/ui-failures/failure-toy-actual.png
  diff:    tmp/ui-failures/failure-toy-diff.png
  replay:  cmd-m,wait:16,wait:16
```

The diff image is the golden faded toward white with each differing pixel red.

`ui.fail(reason)` is not built: `fail` is a keyword in 0.5.x. A test's own check is an `assert`.

Fuzzers want to keep going. They use `ui.tryRun(step)` (T7), `ui.tryExpect(...)` and `ui.tryExpectWindow(...)`, which
`fail UiFailure` instead of panicking.

### Steps, replay, fuzz
`UiStep` is a union of every action (`press(string)`, `text(string)`, `click(Target, string mods)`, `doubleClick`,
`rightClick`, `drag`, `scroll(Target, i64 dx, i64 dy)`, `fill`, `resize(i64, i64)`, `focusWindow`, `requestClose`,
`replyAlert`, `replyFile`, `cancelFile`, `mark`, `wait`). `commit` records `text` (or `mark("")` for ""), as its
events are those. Every action records one; `ui.tape()` gives them, a failed one included.

Unions take no members on 0.5 (BYN1001), so the functions sit on a struct, as `UiFailures.text` does:
- `UiSteps.script(steps)` gives the step line.
- `UiSteps.parse(line)` reads one back, or null on a word that is no step.

A step with no target writes the replay line's own script word (`cmd-2`, `text:<hex>`, `wait:16`, `resize:640x480`).
A replay word has a point where a step has a target, so a step with one writes the target there: `click:<t>`,
`shift-click:<t>`, `click:<t>*2`, `right-click:<t>`, `drag:<t>-<t>`, `scroll:DXxDY@<t>`, and `fill:<hex>@<t>`. A
point target is `XxY`, the replay word itself. Another target is its levels from the outermost in, joined by `/`,
each its fields joined by `.` with strings in hex (`role=row.name=612e747874/role=button.name=44656c657465`). A chord
holding `,` or `:`, or one that reads as another word (`unmark`), is written `press:<hex>`.

So a fuzzer generates `List<UiStep>`, runs it with `ui.run`, and on failure shrinks it by re-running fresh sessions.
It prints the shrunk line for `--ui-script`.

**As built (T10).** A lambda cannot assign a captured `var` and a lambda type cannot `fail` on 0.5.6, so a test body
cannot hand a failure or a line back out of `UiTest.live`. The fuzz loop lives in the kit instead (`fuzz.byn`):
- `UiFuzz.run(start, by: app, for: steps, as: check)` runs the steps through a fresh live session with `tryRun`, calls
  `check(ref ui)` after each one, and gives a `UiFuzzRun`: the first failure's `report`, the `failure` two runs are
  compared by (the report's kind and step line, without the step number), the `replay` line and the `steps` run.
  `check` returns a `tryExpect` report or ""; it should use `now: true`, so it adds no ticks to the line. A step whose
  target finds nothing (`notFound`) is skipped, as the generator cannot know what is on screen; any other failure
  ends the run.
- `UiFuzz.shrink(…, to: failure, …)` is delta debugging over the list: it drops each of n chunks, n from 2 up to one
  step a chunk, keeps a shorter list that still gives the same `failure` (cut after its failing step), and stops when
  no single step can go.

The replay line is `UiFuzzRun.replay`, the session's own `ui.script()`, not `UiSteps.script` of the steps: a step
with an element target has no `--ui-script` word, and the session's line holds the point it clicked. The line takes
the start size as `--size` (`scripts/gallery-macos.sh --size 900x640 --ui-script <line>`).

The fuzz found that a click on an element scrolled out of the window made a script word with a negative point, which
ends the test with a panic (`is no script word`). An action now finds such an element as `notFound`, with the line
`found:   <element>, its centre outside the W×H window; scroll it into view`.

## The headless backend: `Backend.live`
`Platform` has a `stdio` backend: `readEvent` emits `next` and reads one event line per call, and calls go to stdout.
It is **not a new `Backend` case**. `backend == .fake` is tested in eight places (`formats` ~458,
`windowPublishes` ~470, `shapeRun` ~551, `note` ~702, `report` ~920, `write` ~944, the tick sleep in `readEvent`
~1036, `emit`), and a new case would silently lose each one: no AX tree, stdin shaping, dropped calls. So a live
platform is a fake platform (`backend = .fake`) with an optional channel pair. `readEvent` takes its next line from
the step channel instead of `events` when the pair is set, after sending the turn's report. Nothing else changes.
`Platform` already holds an `Owned<dyn IPlatformHost>?`, so the unique channel ends add no new restriction.

The report holds the published tree, the calls since the last report and the presented frame.

**Start.** `UiTest.live` sends `resize <width> <height>` first, as `UiTest.fake` does (`ui.byn` ~180), and runs the
body only after the report that follows it. So the first frame is drawn and `published` is full when the body
starts.

**End.** When the body returns, the session sends `quit`. Then it ends the scope and reads the calls the app made
after its last `readEvent`, such as `loop.flush` on the way out (`demo/hello/main.byn` ~54). It checks those for
budget and hang lines.

**A hung app.** The live platform times the app's thread CPU from each line it hands out, 5 s by default
(`UiStart.hangMs`), as decision 005 measures handlers. When `nextEvent` would give a posted event or a wake past
it, the platform sends a last report marked `hung`, closes the link and gives the app `quit`. The session fails
that step with `appHung`, naming the step and the last event sent. A busy `post` loop ends the test instead of
hanging it. A handler that never returns to `nextEvent` still hangs it: fibers share one thread on 0.5.x, so no
timer fiber can run, and spec 013's hang watchdog thread only writes to stderr.

So a headless live test and a `UiTest.fake` test with the same script see the same frames. That is tested (A4).

## Phase 2 and later (not in this spec)
- Native: `live` on `NativePlatform`. `next()` takes a queued step if there is one and otherwise pumps AppKit, as the
  driven window does now. Same tests, real window: `UiStart.backend = .native`, or `LAWH_UI_BACKEND=native` for the
  whole run. It needs a `needs` field on `UiStart` and a skip (Bayān ask `Test.skip`, 2026-12-17).
- Out-of-process: the spec 007 client behind the same `ui` calls.
- Stored closures (Bayān ask 2026-12-17) would allow `Fuzz.window(...)`. `ref` returns add nothing this needs.

## Migration
1. Build the session in `kit.ui.testkit` and the live channel pair on the fake platform. Change no existing test.
2. Port `tests/ui-gallery.test.byn` and the checkbox driver scene as the proof (A2, A3). Their `gl*` helpers go.
3. Port the other `UiTest.fake` suites that inspect state midway, file by file. Plumbing tests of the platform and
   driver stay as they are.
4. Document it in `010-using-lawh.md` as the way apps test. Tell Midad and Dalil on the board.

## Acceptance
- A1. `UiTest.live`, `kit.ui.testkit.el` and the live platform exist, and `bayan test` passes on the pinned Bayān.
- A2. `ui-gallery` T2 reads as in "Start" above and passes. Breaking it, by deleting the cmd-2 handler, fails with a
  `timeout` report naming step 3 (the first `expect` after `press("cmd-2")`), the expected and actual names, and the
  replay line.
- A3. The checkbox scene: click ticks Wrap, Space unticks it. The test is 6 lines in the body and replaces nothing in
  the native driver check. The scene's `run` moves from `driver/checkbox/main.byn` into an importable module so a
  test can call it.
- A4. Parity: for 10 scripts from the gallery suite, a live run and a fake run give equal `UiTest.frames` and equal
  `published` trees.
- A5. Each failure kind has a test that triggers it and compares the report text.
- A6. A 200-seed × 100-step headless fuzz of the gallery runs through `ui.run`, shrinks a planted failure to at most 3
  steps, and prints a line `--ui-script` replays to the same failure. (T10: the 200 seeds run under
  `bayan test --nightly`, 20 seeds a case, as one process of 200 runs passes the 2 GB memory limit; the default run
  takes 3 seeds of 40 steps.)
- A8. `UiSteps.parse(UiSteps.script(steps))` gives back `steps` for a 1,000-step generated list.
- A9. A planted over-budget handler fails a live test with `overBudget`. A planted endless handler fails with
  `appHung` within the limit. An app that returns early fails with `appExited`. None of the three hangs the test run.
- A7. No headless test is cited as covering a real-window behaviour. The native checks listed under Non-goals still
  run in `scripts/` and pass.

## Decided (owner, 2026-12-17)
- Q1. The finder is **`el`**, lower case. It is a module (`kit.ui.testkit.el`) of free functions, so `el.button("Save")`
  is a module-qualified call, like `gallery.run`, and breaks no naming rule. Probed on 0.5.6. A type would have to be
  PascalCase (`El`), and so would a struct holding static functions. `el.button("Save")` is a description, not a
  search. Nothing is looked up until an action or check uses it, and it never yields null: a missing element is a
  `notFound` report after the auto-wait. Rejected names:
  - `Find` reads as an eager search that may return null (.NET `List.Find`).
  - `Get` reads as possibly null to readers from databases.
  - `Element` is taken twice.
  - `By` reads as the agent of the action.

  The only call that can come back empty is `ui.nodes(...)`, a list. One cost: a test local named `el` would hide the
  module, so don't name locals `el`.
- Q2. `UiStart.ticks` defaults to 30 frames (0.5 s of fake time).
- Q3. `press` takes chords only. Text goes through `type`, which records `text:<hex>` itself.
- Q4. Scroll is one verb per direction, in whole points: `ui.scrollDown(el.list("Files"), by: 120)`, `scrollUp`,
  `scrollLeft`, `scrollRight`. The owner's `by: -120x` (a unit literal per axis) needs one `scroll` taking either an
  `x` or a `y` unit. Bayān has no overloading: a second `scroll` is BYN2006, and a `y` value where an `x` is expected
  is BYN2202 (probed), so that form can't be written in 0.5.x. Directions are physical, as the platform's scroll
  event is, RTL included. A trackpad diagonal is two calls. Dragging a scroll bar's thumb is `ui.drag`.

  Scroll-bar indicators like VS Code's overview ruler (errors, search hits, changes, the caret line) are a later
  control. Each marker would be a child element of the scroll bar with a role and name ("error, line 40"). VoiceOver
  can then read them, and a test finds them with `el.role(.scrollBar)` and `.inside(...)`, with no new test API.

## Revision 2 (after Neon, 2026-12-17)
Taken from Neon's review:
- **Blockers:**
  - the live platform is the fake plus a channel pair, not a new backend case;
  - the start handshake (`resize` before the body);
  - the end flush;
  - `appHung` with a watchdog;
  - `appExited` on every event of a multi-event word;
  - cumulative tick time;
  - spec 013 budget and hang reports fail a live test;
  - roles through `MacRole.of`;
  - `textArea` dropped;
  - `.range`, `.mixed`, `.expanded` and `.selected` added;
  - UTF-16 selection offsets.
- **Should fix:**
  - canonical chord order (`shift-cmd-z`), with any order accepted;
  - pointer word `text`;
  - positional union payloads (probed: a particle there is BYN1001);
  - actions auto-wait;
  - check once before ticking, and `now: true`;
  - A2 step number;
  - A3 importable scene;
  - A4 compares trees;
  - A8 and A9.

## Changes while building (T3–T6, 2026-12-17)
Each is written into the sections above:
- `Target.resolve` gives indices into the tree, not nodes (BYN3003).
- `inside` takes up to three enclosing levels (BYN2780).
- `nth` counts from 0.
- `node` and `nodes` never wait (BYN5101); `expect` does.
- `focusWindow(focused:)` (BYN2305).
- `requestClose` sends a new script word, `close-request`.
- `commit` records `text:<hex>`.
- `UiStart.name` heads a report.
- `ui.fail(reason)` is not built (`fail` is a keyword).
- `tryExpectWindow` joins `tryExpect`.
- `goldenMismatch` adds a `first:` line.

## Changes while building (T7, 2026-12-18)
- `UiSteps.script` and `UiSteps.parse` sit on a struct, not on `UiStep` (union members are BYN1001 on 0.5).
- A step with a target writes the target, not the point it hit, so its words are not all `--ui-script` words.
- `UiStep` has no `commit`: it records `text` or `mark("")`.
- `ui.tape()` gives the steps a session ran.

## Changes while building (T8, 2026-12-18)
- `appHung` comes from the platform, not a timer fiber: one thread runs every fiber on 0.5.x, so nothing runs while
  the app spins. The platform checks its CPU deadline where `nextEvent` gives a posted event or a wake, reports
  `hung`, closes the link and gives the app `quit`, so no scope is canceled. One limit for the whole run
  (`UiStart.hangMs`, `UiLink.hangMs`), not a deadline sent with each step. A handler that never comes back to
  `nextEvent` still hangs the test; spec 013's watchdog thread writes `hang … (stuck)` to stderr and does not exit
  (the plan said it exits).
- After `appExited` or `appHung` the session sends no more lines; each later step fails with `appExited`.
- The clocks moved to `kit.platform` (`PlatformClock.now`, `cpuNow`); `HandlerBudget.now` and `cpuNow` call them.
- `UiTest.frames` still panics on budget and hang lines; a session reads frames with `UiTest.framesOf`, which does
  not, so a caught `overBudget` or `hang` does not come back as a panic.

## Changes while building (T9, 2026-12-18)
- A2's broken case is not a deleted handler in the test, because a test can't edit the app. It runs the gallery with
  an empty Arabic catalog: cmd-2 then shows no Arabic text, and the test compares the whole `timeout at step 3`
  report. Deleting the cmd-2 line by hand gives the same report.
- A new look, `ui.tree()`: the whole published tree of the latest report. A4 compares it with the fake's
  `published`.
- A lambda can't capture a `List` (an implicit copy, BYN2780). A4's body parses its script line inside the lambda.
- The checkbox scene's loop is `demos.checkbox`'s `run` (`src/demos/checkbox/`). driver/checkbox reaches it through a
  `demos` symlink, as tools/budget does.
