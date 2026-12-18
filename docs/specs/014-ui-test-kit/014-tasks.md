# 014 tasks — UI tests, phase 1 (headless)
Spec `014-spec.md`, plan `014-plan.md`. Tick each task here and in `work/tasklist.md`.

- [x] T1 Live link on the fake platform: `Platform.live`, `UiReport`, `readEvent` over the channels, a closed
  channel reads as `quit`. Tests: a toy app loop sees steps in order, and reports carry `published` and the calls.
- [x] T2 `UiTest.live(UiStart, by:, for:)` and `UiSession` with `press`, `node`, `nodes`, `calls`, `frame`, `script`.
  Include the start handshake (`resize`, then the first report) and the end (`quit`, scope exit, the tail calls). Run
  it against `gallery.run`. Prove the borrow shape first (plan, risk 1).
- [x] T3 `kit.ui.testkit.el`: `Target`, builders (`button checkbox textField label list row menuItem text id key
  focused point role`), refinements (`named inside nth`), and resolution through `MacRole.of`, with none / one /
  many and the nearest elements. Unit tests on hand-built node lists. Done: `el/target.byn`, `tests/ui-el.test.byn`.
  `resolve` gives indices into the tree (a node returned from a span borrows it, BYN3003); `nth` counts from 0;
  `inside` takes up to three enclosing levels, so `Target` stays a plain value (a `List` or `Arc` field makes it
  unique, BYN2780).
- [x] T4 Actions: `type click doubleClick rightClick drag scrollDown scrollUp scrollLeft scrollRight fill resize
  focusWindow requestClose replyAlert replyFile cancelFile mark commit wait`. Chord canonicalization and `badChord`,
  one event per `readEvent` for multi-event words, and `appExited` on a closed channel. Targets auto-wait. Done:
  `session.byn`, `chord.byn`, `tests/ui-act.test.byn`. `focusWindow(focused:)` (a bool argument must be named,
  BYN2305). `requestClose` needed a script word: `close-request` (options.byn; a driven window does not post it
  yet). `node`/`nodes` stay looks that never wait (a noun can't take `ref this`, BYN5101); `expect` waits.
- [x] T5 Checks: `UiExpect` (`named value ticked mixed enabled focused selected expanded selection range count gone
  leftEdge rightEdge top bottom size frame`) and `UiWindowExpect` (`title edited alert pointer golden`). Check once,
  then tick with cumulative fake time up to `UiStart.ticks`; `now: true` never ticks. Done: `expect.byn`; the
  gallery T2 test waits by `expect` (no `ui.wait`). `golden` moves to T6 with `goldenMismatch` (it needs the
  raster and a file read).
- [x] T6 `UiFailure` and the one report formatter. A5: each kind is triggered and its text compared. Done:
  `failure.byn` (`UiFailure`, `UiFault`, `UiFailures.text`), `src/kit/ui/testkit/failure.test.byn` (a sibling test, so
  it reaches the private `tryClick`/`tryPress` that T7's `tryRun` will use). Each action is a private `try` form that
  fails `UiFailure`, and a public one that panics with the report; `tryExpect` and `tryExpectWindow` are public.
  `UiWindowExpect.golden(path)` reads the PNG from the package root (`capabilities: [.fs]`), rasterises the last frame
  at the window size scaled to fit 256, and writes expected, actual and diff images to `tmp/ui-failures/`. Golden:
  `testdata/ui/failure-toy.png`. `appHung` is formatted and tested on a built value; T8 raises it. `UiStart.name`
  heads a report. `ui.fail` is not built (`fail` is a keyword).
- [x] T7 `UiStep` with `script`/`parse`, `ui.run`/`ui.tryRun`/`ui.tryExpect`. A8: a 1,000-step round trip. Done:
  `step.byn` (`UiStep`, `UiSteps.script`/`parse`/`word`/`read`), `Target.script`/`el.Target.parse` in
  `el/target.byn`, `ui.run`/`ui.tryRun`/`ui.tape()` in `session.byn`; the word-only actions run through `tryRun`.
  `tests/ui-step.test.byn` (A8, every kind, Arabic, quotes, commas, `cmd-,`); `failure.test.byn` checks that
  `tryRun` on a missing element fails with `notFound`. `tryExpect` and `tryExpectWindow` were public from T6.
- [x] T8 `overBudget` and `hang` from report calls and the tail. `appHung`, as the plan says. A9. Done: the live
  platform times the app's thread CPU from each line it hands out (`PlatformClock.cpuNow`, moved out of
  `HandlerBudget`); `nextEvent` giving a posted event or a wake past `UiLink.hangMs` (`UiStart.hangMs`, 5000) sends a
  last report marked `hung`, closes the link and gives the app `quit`. The session fails that step with `appHung`
  and sends no more lines (`gone`): later steps fail with `appExited`. `uiTryLive` is the `fails` twin of the tail
  check. `UiTest.frames` panics on budget and hang lines as before; the session reads frames with
  `UiTest.framesOf`, which does not, so a caught `overBudget` or `hang` stays caught. Tests in `failure.test.byn`:
  over budget and hang from a real `UiLoop`, a budget line after the loop returned (tail), and a busy `post` loop
  that fails with `appHung` in 50 ms (replacing T6's hand-built one).
- [x] T9 Port `tests/ui-gallery.test.byn` T2 (A2, plus the broken-handler report). Move the checkbox scene's `run`
  into an importable module and test it (A3). Parity: 10 gallery scripts, live vs fake frames and trees (A4). Done:
  T2 reads as in "Start" (`name: "ui-gallery T2"`). "T2, broken" runs the gallery with an empty Arabic catalog, so
  cmd-2 shows no Arabic text, and compares the whole `timeout at step 3` report. Deleting the cmd-2 handler gave the
  same report (checked by hand, 2026-12-18). The scene's loop is `src/demos/checkbox/checkbox.byn` (`demos.checkbox`'s
  `run`); driver/checkbox imports it through a `demos` symlink. `tests/ui-checkbox.test.byn` has 6 lines in the body.
  `tests/ui-parity.test.byn` runs 10 gallery scripts as `UiSteps.parse` steps through `ui.run` and with `UiTest.fake`,
  then compares every frame (fills, runs, shaped texts, paths) and every field of the tree as text. The live tree
  comes from the new look `ui.tree()`. A test fails when one side gets an extra `tab` (checked by hand).
- [x] T10 Headless gallery fuzz through `ui.run`, shrink, `--ui-script` replay (A6). Done: `UiFuzz.run` and
  `UiFuzz.shrink` (`src/kit/ui/testkit/fuzz.byn`; spec "Steps, replay, fuzz", As built). `tests/ui-fuzz.test.byn`
  generates gallery steps from a seed (`EditRng`): chords, text, clicks by test id and on points, double and right
  clicks, scrolls, drags, waits, resizes, focus. After each step: no more than one element focused, and the heading,
  five controls and the status bar there once unless a modal dialog is open (it then holds the tree alone). 3 seeds of
  40 steps by default; `--nightly` runs A6's 200 of 100 (10 cases of 20; all hold, 2026-12-18). The planted rule (Wrap
  never ticked in Arabic) fails seed 11's 100 steps; they shrink to 3 steps, and its replay line
  `click:444x296,cmd-2,end` fails the same way through `UiTest.fake` and live. The fuzz found a panic on a click at an
  element scrolled out of the window; `spot` now fails it with `notFound`. Native replay:
  `scripts/ui-fuzz-replay-macos.sh` (window against snapshot); not run, the display was asleep and the screen locked.
  Fuzz runs use `ticks: 2`: memory the gallery uses per frame is not given back between runs (work/todo.md).
- [x] T11 `docs/architecture/010-using-lawh.md` section "Testing your app", a lesson line, and a board line to
  Midad and Dalil. A7: the native checks still run and pass.
  Done 2026-12-18: section on dev (f09d8ef); board line in the v0.1.0 post; A7: ui-check (25), driver-accept,
  look-check, driver-checkbox and ui-fuzz-replay all pass on dev 4b9aaa7 with the screen awake.
