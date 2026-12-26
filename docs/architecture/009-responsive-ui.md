# 009 — Responsive UI

Spec: `docs/specs/013-responsive-ui/013-spec.md` (R1 to R12), plan beside it. Code: `src/kit/ui/run/` (`import
kit.ui.run`). Laws: L031, L032, L033.

## The rule

The UI thread never blocks and never runs unbounded work. Handling an event, changing state, laying out and drawing
stay on it, each within the handler budget (R2). Everything that waits on the OS (file, network, process, lock, sleep,
a blocking C call) or whose length grows with the data (sorting 100,000 items) goes to a task. Waiting that only parks
a fiber is allowed: the window keeps answering. An app that breaks the rule is caught by the budget report and the
hang watchdog (below), not prevented, until Bayān marks blocking C calls.

## Tasks

`Task<I, O>` is the UI side of one kind of background work, kept on the UI thread. The executor runs elsewhere and
gets its ends from `t.server()`.

| Call | Does |
|---|---|
| `Task.make(policy)` | A task with a `TaskPolicy`. |
| `start(input)` | Launches a job, or not, per the policy; returns false when `drop` refused it or after `stop`, changing nothing. |
| `cancel()` | Cancels every running job and forgets the queued inputs. |
| `take()` | The jobs that finished, in completion order; never parks. |
| `progress()` | The newest reported number when it moved since the last call, else null. |
| `stop()` | Ends the executor. |
| `status` | `TaskStatus`: `idle`, `running`, `succeeded`, `failed`, `cancelled`. `running` while any job is out, a cancelled one too; then how the newest finished job ended, in whatever order they finished. |

The executor is `run.serve(t.server(), by: work, at: waker)`, spawned in a scope, with `work` a function
`(I, TaskProgress) -> O?` that may suspend: it runs as a fiber, for I/O. `run.serveCompute(t.server(), by: work, at:
waker)` runs the work on the compute pool for CPU work. A function value cannot cross to a compute worker (BYN6017),
so the work there is a method `run` of a type with nothing in it that implements `run.ITaskWork<I, O>`. A job is data
only. A null result is a failure; cancelled work gives no value.

Each `start` gives the job the next generation number. `take` drops a result that was cancelled, was cancelled by a
scope, or, under `replace`, is older than the newest generation. Dropped results are counted in `dropped`; a result
that survives is never for a request a newer one replaced. A job cancelled while it ignores cancellation still comes
back, and is dropped the same way.

A result reaches the UI like this: the executor sends the result, counts it, and calls the waker; the waker is
`Platform.waker()`, a `CountWaker`, and the loop's `nextEvent` turns the moved count into one `wake` event, however
many wakes there were. The app calls `take` (and `progress`) once per frame. Progress is one shared cell, so the newest
value wins and the UI sees at most one update per call.

```
var t = QueryTask.make(.replace)
scope {
    spawn run.serve(t.server(), by: slowUpper, at: p.waker())
    let _ = t.start(query("a", at: 200, by: commits))
    run.advance(25)
    let _ = t.start(query("ab", at: 200, by: commits))
    run.advance(300)
    let r = t.take()     // one result, generation 2; the first was cancelled and dropped
    t.stop()
}
```

## Policies

`TaskPolicy` says what `start` does while a job runs.

- `replace`: cancel the running jobs, launch the new one. A search box.
- `drop`: refuse the new one, `start` returns false. A submit button.
- `queue`: keep the input, first in first out; it launches when `take` sees no job running. Ordered changes.
- `concurrent`: launch alongside. Independent jobs.

## Scopes

`TaskScope` ties jobs to the life of an app, a window or a view: `TaskScope.make()` for the app, `child()` for a window
in the app's and a view in the window's, `share()` for another handle. `t.bind(to: ref scope, critical:)` registers
every job the task launches from then on with that scope and each one around it.

`scope.close()` cancels the scope's jobs and its children's, except critical ones, and a job registered with a closed
scope is cancelled as it registers (unless critical). `take` drops what the cancelled jobs give. A critical job (a
save) is not cancelled by `close`; `scope.holding` is true while one runs, or has finished and `take` has not yet got
its result. A job the executor never takes (after `stop`) counts as taken, so it holds nothing.

`CloseGuard` is the rule an app follows. `CloseGuard.make(window, as: app, for: message)`; call `request(ref p, for:
kind)` on each `closeRequest` and `quitRequest` event and `check(ref p)` after every `take`.

- A close request closes the window scope, then closes the window at once when nothing critical holds; else it shows
  the progress sheet (`Platform.showBusy`, the kit catalog's `busy-finishing`) and closes the window when the hold ends.
- A quit request does the same with the window and app scopes, and answers `replyQuit(quit: true)` when they no longer
  hold. This is the owner's interim behaviour (spec R8, 2026-12-13): until the AppKit callbacks land (P8), the quit is
  cancelled, the window's own progress sheet shows, and the app quits when the save ends. At logout or shutdown macOS
  reports that the app cancelled.
- A quit asked while a close waits takes its place. Repeated requests add nothing.

## Budgets, hang report and busy indicator

Set by T14 from the measurements below (decision `docs/decisions/2026-12-16-005-handler-budget-cpu-time.md`). R1 is
one frame interval (16.7 ms at 60 Hz), input to commit.

| Constant | Value | File | Meaning |
|---|---|---|---|
| `handlerBudgetMs` | 12 | `budget.byn` | A handler span that uses this many ms of UI-thread CPU time or more is reported. |
| `hangThresholdMs` | 2000 | `watchdog.byn` | The UI thread out of its event loop this long is reported; stays above the handler budget. |
| `busyShowAfterMs` | 300 | `busy.byn` | Work runs this long before progress shows. |

### Measured (T14, 2026-12-13, commit f3d01de)

`budget input 30` (`tools/budget/main.byn`): a `Ui` on the fake platform and fake measurer holding the gallery, a
100,000-row list and a 1 MB area (20,000 lines), 900x640; per input kind, `handle` is `ui.handle` alone and `commit`
is from before `ui.handle` to the end of `endFrame`. Built binaries, 30 runs each, milliseconds.

| Kind | wlt1 handle max | wlt1 commit p95 / max | mb1 handle max | mb1 commit p95 / max |
|---|---|---|---|---|
| click | 0.009 | 2.396 / 2.397 | 0.007 | 1.146 / 1.151 |
| key | 0.020 | 2.492 / 2.496 | 0.012 | 1.188 / 1.191 |
| focus (Tab) | 0.018 | 3.653 / 3.661 | 0.015 | 1.955 / 1.961 |
| scroll (3 rows) | 0.011 | 2.979 / 3.001 | 0.007 | 1.580 / 1.584 |
| area-key (1 MB) | 0.437 | 3.221 / 3.326 | 0.227 | 1.605 / 1.705 |
| resize | 0.001 | 3.592 / 3.610 | 0.000 | 1.886 / 1.896 |
| first frame | | 72.252 | | 77.480 |

Hosts: wlt1 (Windows x64, headless, the slowest host and the reference for headless budgets); mb1 (MacBookPro18,2).
The fake measurer does no real shaping, so real-window commits cost more; T15 measures those. The ordering R2 < R1 <
R10 puts the handler budget under one frame (16.7 ms at 60 Hz). On a wall clock that budget failed UI tests under
parallel load (L027 once failed at 54 ms against 50), so spans are charged the thread's CPU time instead.

### Measured (T15, 2026-12-14, mb1, real window)

`scripts/driver-latency-macos.sh --runs 30` on mb1 (MacBookPro18,2), pinned Bayān 0.5.3: one driven window per pass,
the `--ui-script` input stamped on the OS clock (`inputNs`), measured to the end of the frame's commit (`latency`
trace line). `present` sets the layer's contents with no vsync wait, so this is input to frame submitted, not to photons.
Microseconds; the host's load average was 64 during the run, so these are upper figures.

| Kind | Program | n | median | p95 | max |
|---|---|---|---|---|---|
| click | `driver/button` | 30 | 172 | 269 | 834 |
| key (letter, `text`) | `driver/field` | 30 | 2151 | 3457 | 6759 |
| focus (Tab) | `demo/gallery` 900x640 | 30 | 4136 | 5490 | 6430 |

Every p95 is under one 60 Hz frame (16,667 µs), R1's budget.

A budget overrun: `HandlerBudget` charges one span at a time the UI thread's CPU time (`cpuNow`,
`CLOCK_THREAD_CPUTIME_ID`; not `Uptime`, which is the virtual clock under test and does not move while a handler
loops), and keeps its wall time in `lastNs` for the latency trace. `UiLoop.next` opens the span of each event, named by
its event kind (`key`, `mouseDown`, ...; `UiLoop.name` renames it), and `frame` or `endTurn` closes it. Kit input,
layout, draw and commit are spans too (`BudgetPhase`). A span at or over the limit in a development build gives a
`BudgetReport`, and `Platform.report` is given `budget <name> <ms>ms <phase>`. `UiTest.frames` panics on a `budget `
line, so the test that triggered it fails with the name and duration.

The hang watchdog (`run.watchdog`, started by an app, development builds only) is a thread that reads the loop's
heartbeat (`LoopWatch`: turns, phase, event kind, modal depth) and prints `hang <name> <ms>ms <phase> (stuck)` on
stderr. The report is a breadcrumb (event kind and loop phase, not a stack) and diagnostic only: it never signals,
kills or unwinds the UI thread. The stuck clock restarts, so time does not count, when the loop made a turn, is waiting
for an event, is inside the OS's own modal loop (a menu tracking, a native panel; `Platform.shareModal`), or has a
debugger attached. Under test, `UiLoop` itself reports a turn of `hangMs` or more as a `hang ` line, and
`UiTest.frames` panics on it too.

The busy indicator: `BusyLook` takes a task's `status` and a time in ms with `update`. While the status is `running`,
progress shows once `delayMs` (default `busyShowAfterMs`) has passed since work began; any other status hides it and
starts over. `Ui.bindBusy` applies it to a control. There is no minimum on-screen time.

## Testing with the virtual clock

`bayan test` runs on `Io.Simulated`: one thread, a virtual clock, compute children inline. `run.advance(ms)` lets
that much virtual time pass, running every fiber whose timer falls due; `run.runReady()` runs the ready fibers and
moves the clock one nanosecond. A 2 s task takes no wall time. `Platform.fake(script)` is the platform; its `waker()`
is the counting waker, and `nextEvent` gives one `wake` for any number of wakes since the last look, after posted
events.

Bayān 0.5.3 limit: one test binary can hold only one `run.Task` instantiation (a second panics the emitter, `key not
found in map`). Tests reuse `QueryTask = run.Task<Query, string>` from `tests/run-task.test.byn` with `slowUpper`.

## Laws

- L031 (`docs/laws/031-kit-handlers-within-budget.md`): no kit UI handler exceeds its budget in a UI test run. Proof:
  `tests/laws-responsive.test.byn`, and `scripts/check-budget-fail.sh` for the test failing on a report.
- L032 (`docs/laws/032-stale-task-results-never-committed.md`): nothing a superseded or orphaned task produced is
  committed. Proof: `tests/laws-responsive.test.byn` (a seeded model of starts, cancels and closes under every
  policy); the generation check and the scope drops also have unit tests in `tests/run-task.test.byn` and
  `tests/run-scope.test.byn`.
- L033 (`docs/laws/033-ui-tree-changes-on-ui-thread.md`): every UI tree change happens on the UI thread. Proof:
  `tests/laws-responsive.test.byn`, and `scripts/check-ui-send.sh` for the build-time rule.
