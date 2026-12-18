# 013 — Review of Neon's UI test API proposal

Proposal under review: `012-ui-test-api-proposal.md`, written by Neon from the brief `011-ui-test-api-brief.md`.
Neon saw only the brief, not the repo (its own scope note says so). This review checks the proposal against the code
and against Bayān 0.5.5, and probes the one thing the proposal takes for granted.

## Verdict

**Adopt the shape:** a session written one action per line, with value `Target`s (`By.*`), `Expect` unions, a `Step`
tape that prints the replay script, the failure messages from §4, and the capability matrix. That is the API to love.

**Replace the engine underneath.** The proposal assumes a test can hold a live app and poll it
(`ui.expect` between `ui.press` calls). But a Lawh app owns its loop: `gallery.run(ref p, …)` returns only when the
script ends. So the proposal's `Ui.start(AppTarget.demo(...))` and `Ui.mount<A>(app)` have nothing to call. Lawh has no
`IApp`, Lawh cannot name Midad's app (dependency direction), and Bayān 0.5.5 can't store closures.

**The fix works on 0.5.5 today.** Run the app's own `run` function in a fiber on a channel-fed platform, and let the
test fiber feed it one step at a time. A probe (`tmp/session-1217/fiber/`, two tests) established three things:

1. A test fiber can drive a loop running in a spawned fiber one step at a time, and read each reply.
   `spawn appRun(ref host)` borrows a local inside `scope { … }` and compiles.
2. A failing `assert` inside the `scope` fails the test with the normal diagram. It does not hang on the parked app
   fiber.
3. Particle-only labels still hold in 0.5.5. An own-name label (`i64 within`) is BYN5004/BYN5006, even though the
   current spec text allows it.

The platform already has the seam. `Backend.stdio` in `src/kit/platform/platform.byn` emits `next` and reads one event
line per call (`readEvent`, ~line 1013). That is the driver protocol over stdin. A `Backend.live` is the same loop
with `readLine()` swapped for `receiver.receive()` and `emit` swapped for `reply.send`. No new event vocabulary is
needed: steps are the script words the fake and the native driven window already parse.

## What a test looks like

```bayan
test "ui-gallery T2: cmd-2 shows the Arabic texts right to left and keeps the focus" {
    var p = UiTest.live(at: 900.0, by: 640.0)
    var ui = p.session()                       // the test's end: shares the channel senders
    scope {
        spawn gallery.run(ref p, from: GallerySource { arabic: glArabic() })
        defer ui.quit()

        ui.press(Key.tab)
        let focused = ui.node(By.focused())
        assert focused.key == 4294967300

        ui.press(Key.char("2"), by: Mods.cmd)
        let heading = By.id("heading")
        ui.expect(heading, to: .named("كل عناصر التحكم"))
        ui.expect(heading, to: .rightEdge(888.0))
        ui.expect(By.id("button-press"), to: .named("اضغطني"))
        ui.expect(By.key(focused.key), to: .focused(true))
    }
}
```

There are three lines of ceremony: `live`, `session` and `scope { spawn … }`. In exchange, any app runs through its
real entry point, and that includes Midad's. There is no app table and no `IApp`. The session is split from the
platform because the app fiber borrows `p` for the whole scope, so the test needs its own value.

Auto-wait stays deterministic. After each step, the live platform replies with the published AX tree. When an `expect`
is false, the session sends `wait:16` and checks again, up to its tick budget. Headless never sleeps.

## Corrections to the proposal

| # | Proposal | Problem | Change |
|---|---|---|---|
| 1 | `Ui.start(AppTarget.demo(..))`, `Ui.mount<A>(app)`, static app table | Nothing to call. Apps are `run(ref Platform)` functions, and Lawh cannot name downstream apps | `UiTest.live` + `session()` + `scope { spawn app.run(ref p) }` (above) |
| 2 | The session type is named `Ui` | `Ui` is already `kit.ui.control.Ui`, the builder every app takes as `ref Ui ui` | Name it `UiSession`; the variable stays `ui` |
| 3 | Labels `with`, `named`, `into`, `needs`, `within`, `dx`/`dy`, `times`, `button`, `region`, `containing`, `steps`, `args`, `in` | 0.5.5 accepts only `from to until through at by for as` (probe 3) | Rework each signature, e.g. `press(Key, by: Mods)`, `scroll(Target, by: Delta)`, `expect(Target, to: Expect)`, `expect(…, until: Ticks)`. Fold the rarely used parameters into one value (`Click { count, button, mods }`) |
| 4 | `enum Key { a, b, …, char(string), fn(i32) }` | An enum with payloads is a `union`, and 26 letter members duplicate `char` | `union Key { tab, enter, …, char(string), function(i32) }` with letters through `char` |
| 5 | `defer ui.dispose()` | With a live app, ending the session must stop the app fiber, or `scope` waits forever | `defer ui.quit()` inside the scope sends `quit`. A forgotten quit is a hang, so `UiSession` should also quit when dropped, if 0.5.5 lets a struct run code on drop. Otherwise use a lint or a doc rule |
| 6 | `waitUntil(…, by: (ref Ui) -> bool)` | Lambda parameters are names only, and a lambda passed as an argument is fine. The design works, but the `ref` in the type is unverified | Keep it and probe it when implementing |
| 7 | `SKIP` for an undeclared capability | `bayan test` has no runtime skip, only `@nightly` and a skipped `comptime if` branch | A capability the backend lacks gets `return` plus a printed `skip: needs nativeWindow`. Ask Bayān for `Test.skip(reason)` as a non-blocking line |
| 8 | Native in-process backend via `InProcess<MacHost>` | That is the driver transport, not the app's own window | Phase 1 is headless `live` only. Native comes from the same `live` backend on `NativePlatform`: `next()` takes a channel step when one is queued and otherwise polls AppKit, as the driven window does today. The out-of-process driver stays as it is |
| 9 | Test 4 (`MemoryFiles`, `MidadApp.open`) | Invents Midad's API | An illustration only; Midad owns its file seam |
| 10 | `assert false, $"…"`, `asSpan()`, `withoutRange` | Not 0.5.5 | Use `ui.fail(reason)` / `.span` / hand-written slicing |

## What stays from the proposal unchanged

- `By` / `Target` as pure values with `inside` and `nth`. Value chaining is legal on 0.5.5.
- The `Expect` / `WindowExpect` unions, with the tolerance carried on `.frame`.
- `Step` as the single input vocabulary: `ui.run(step)` for fuzzers and `Step.toScript` for `--ui-script`. Shrinking
  reruns a fresh session per candidate.
- The failure text of §4: step number, sought vs found, nearest nodes, hint, replay line. This is the part users feel
  most.
- The migration order of §6. Driver programs go first, `UiTest.fake` stays for plumbing tests, and the script string
  stays the wire format.
- The §5 verdicts. `ref` returns are low value, and stored closures are the real win: they would remove the `scope`
  ceremony through `UiTest.with(app, by: ui => …)`, and they enable `Fuzz.window(...)`.

## Open for the owner

1. Which start? **A**: the test writes `scope { spawn app.run(ref p) … }` itself. **B**: one call,
   `UiTest.live(by: (ref p) => app.run(ref p), for: (ref ui) => { … })`, which hides the scope, the spawn and the
   quit. Both are probed on 0.5.5 (`tmp/session-1217/fiber/tests/live.test.byn`, including a failing assert inside B's
   body, which fails without hanging).
2. Is the name `UiSession` right?
3. Should the spec cover the headless `live` backend only (phase 1), with the native and driver backends as later
   specs?

On answers, this becomes the next spec (`docs/specs/<NNN>-ui-test-api/`).
