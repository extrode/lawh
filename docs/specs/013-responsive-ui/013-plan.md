# 013 — Plan
Spec: ./013-spec.md

## Approach

**The UI thread is a fiber scheduler whose idle wait is the OS event wait.** Lawh already owns its macOS loop: it
polls `nextEventMatchingMask:untilDate:inMode:dequeue:` itself (`src/kit/platform/macos/appkit.byn:1053`) and
`Platform.nextEvent` already `uses suspend` (`src/kit/platform/platform.byn:678`). So no second run loop is needed:
the frame loop runs UI fibers until none is ready, then waits for the next OS event with a deadline equal to the
next timer. Work finished elsewhere comes back through a channel; the sender wakes the UI thread by posting an
application-defined event to the app's own queue (the same `postEvent:atStart:` path the driver uses), so the wait
returns at once. Results, errors, cancellations and progress are drained from that channel once per frame, before
style and layout (R4).

**One task API on top of Bayān fibers.** `ui.task(policy:, scope:, critical:) { work }` starts the work as a fiber
for I/O (`uses suspend, fs, net`) or on the compute pool for CPU work (sendable inputs only, Bayān BYN6017/6018).
The `Task` value is the one observable status (R4); its `generation` increases per start, and a result is applied
only if its generation is the task's current one and its scope is alive (R6, law L-b). Policies replace / drop /
queue / concurrent are a small state machine in the task, not in each app.

**Three enforcement tiers, named.**
- (a) Build time now: **does not exist on Bayān 0.5.3** (probe 2026-12-12, lawh `tmp/probe-effects/a.byn`): a
  function type cannot carry a `uses` clause (`(() uses alloc -> void h)` is BYN1003), and a handler declared
  `uses fs, alloc` passed to a `() -> void` parameter compiles and runs. Until Bayān adds effect-restricted function
  types, R3's acceptance case (a sync file read in a click handler) falls to R2's run-time report. When it lands, kit
  handler types declare `uses alloc, suspend` and omit `fs`, `net`, `process`.
- (b) Build time later, board asks to Bayān: effect clauses on function types, a `blocks` effect for C calls, and
  `Mutex` waits as an effect.
- (c) Run time: handler budget (R2) and hang watchdog (R10), both reading a heartbeat the UI loop writes.

**Why not threads per task or a separate UI thread.** AppKit requires UI on the main thread, and Bayān fibers never
move threads, so the UI thread stays the main thread and only the work moves. A thread per task loses cancellation
scopes and costs more than a fiber.

## Design after the T1 probes (2026-12-13)

The probes (`docs/lessons/for-ai.md`, 2026-12-13 spec 013 entries) change the shape of the task API, not what it
does:

- **No stored callbacks.** Bayān 0.5.3 cannot store a capturing closure (BYN3223), and a struct with a function field
  is not sendable (BYN6017). So there is no `onResult { … }`. A finished task shows up as a `wake` event on the
  platform's one queue, and the app takes the results with `task.take()`, the same way it reads `control` events today.
  The work function is passed once, when the app spawns the task's executor fiber (`run.serve`) in its loop scope.
  Jobs carry only data: the input, the generation and a `CancelSource`.
- **No non-blocking receive.** There is no `tryReceive`, so each results channel is paired with an atomic count the
  sender bumps after it sends. `take()` receives exactly that many items and never parks the UI thread.
- **Fibers on the UI thread run only when the loop yields.** `MacHost.next` blocks in C, and fiber timers do not
  shorten the AppKit wait. So the loop yields once per turn and, while any task runs, caps its wait at a few
  milliseconds. With nothing running it waits idle. Compute results also post an application-defined event
  (`postEvent:atStart:` from the worker thread; probe (c): 100 of 100 wakes), so a compute-only task wakes an idle
  wait at once.
- **The waker is generic, not `dyn`.** `comptime if` is not built, and `kit.platform` cannot call AppKit. So
  `kit.platform` defines `interface IWaker` and a counting waker. `kit.platform.macos` adds one that also posts the
  AppKit event, and `run.serve<…, W>` takes `W : IWaker`. Both bump the platform's wake count; `Platform.nextEvent`
  returns one `wake` event when the count moved. The fake platform does the same, so tests see the event the window
  would.
- **Tier (a) stays unavailable.** A function type's `uses` bound is enforced only for `suspend` (BYN6005); `fs` and
  `alloc` pass. R3's acceptance falls to R2's report, as planned.

## Tech / dependencies

- **Bayān v0.5.3** (fibers, `scope { spawn }`, `scope(workers: .compute)`, cancellation, `shield`, channels with
  `trySend`, `Atomic`, `Mutex`). Lawh pins v0.5.2 today; moving the pin is a deliberate commit after 0.5.3's tests pass
  here and **needs the owner's OK for the download**. Every task below except T0's audit depends on it.
- No new libraries. macOS: `postEvent:atStart:` (already used), `statfs` for the save helper, `fsync`/`rename` via
  `extern c`; signatures checked against the SDK headers in the task.

## Changes by area

- `src/kit/ui/run/` (new module `kit.ui.run`):
  - `loop.byn` — the frame loop: run ready UI fibers, drain the completion channel, style, layout, paint, commit,
    wait for the OS event with the timer deadline. Heartbeat and phase breadcrumb written to an `Atomic` each step
    (R1, R3c, R12).
  - `task.byn` — `Task`, policies, generations, status with the show-after delay, progress coalescing (newest wins,
    once per frame) (R4, R6, R7).
  - `scope.byn` — view, window, app scopes; closing cancels; critical tasks hold window close (standard progress
    sheet) and app quit (`applicationShouldTerminate:` reply later) (R8).
  - `budget.byn` — handler timing, development report with name, duration and phase; test failure hook (R2).
  - `watchdog.byn` — a thread that reads the heartbeat; past the hang threshold it reports the breadcrumb (handler,
    phase) in development builds; never kills; paused while an OS modal loop runs (flag set around the menu-tracking
    and panel calls the platform makes) and while a debugger is attached (`sysctl` `P_TRACED`) (R10).
  - `trace.byn` — per-frame trace: input time, each handler and duration, style, layout, paint, commit; written as
    lines through the existing event-log path (`--log-events`) (R12).
- `src/kit/platform/macos/appkit.byn` — wake event for completions; modal-loop flag; input timestamps from
  `NSEvent.timestamp` to measure input-to-commit (R1).
- `src/kit/platform/platform.byn` — `Platform.fake` gains a test scheduler and virtual clock: `advance(ms)`, `runReady()`
  (R11).
- `src/kit/ui/testkit/` — `UiTest` runs on the test scheduler; fails on any budget or hang report; asserts on trace
  (R2, R10, R11, law L-a).
- `src/kit/ui/control/` — handler parameter types declare effects per tier (a) (R3a); `list.byn` and the text-area
  path build only visible rows and lines and load data through a task (R9); busy look bound to `Task.status` (R7).
- `src/kit/ui/node/` — tree mutation entry points assert the UI thread at run time (thread id captured at start),
  compile-time where Bayān's sendability already forbids sending `ref Ui` to a worker (R5, law L-c).
- `src/kit/io/save.byn` (new) — atomic save: temp file in the target's directory, write, `fsync`, `rename` over the
  target; cancellation checked before the rename; a failure unlinks the temp and leaves the target (R6, R8). On
  macOS, `rename(2)` within one local APFS or HFS+ volume replaces atomically. On other file systems (SMB, NFS,
  exFAT, FAT, and anything `statfs` names otherwise) atomicity is not promised: the helper still writes temp then
  renames, and returns a `notAtomic` note the app can show. The task tests the claim per filesystem it can mount and
  records what it measured.
- `tools/budget/` — measure R1 fraction, R2, R7 delay, R10 threshold on the reference machine, kept in
  `docs/architecture/` with the numbers, ordered R2 < R1 < R10 (R1, R2, R7, R10).
- Docs: `docs/architecture/<next>-responsive-ui.md` (the rule, the task API, policies, scopes, how to test with the
  virtual clock); constitution Testing gains: every UI test runs under budget and hang checks.

## Data / interfaces

```
public enum TaskPolicy { replace, drop, queue, concurrent }
public enum TaskStatus { idle, running, shown, succeeded, failed, cancelled }  // shown: running past the delay
public struct Task<T>
    TaskStatus status; u64 generation
    void start(ref Ui ui, ...work...)          // one call from UI code
    void cancel(ref this)

let search = ui.task<List<Hit>>(policy: .replace, scope: .view(results))
search.start(ui) { q -> index.find(q) }        // compute pool; q is a copied string
search.onResult { hits -> ui.setRows(results, hits) }   // runs on the UI thread, never if superseded
let save = ui.task<Unit>(policy: .drop, scope: .window(w), critical: true)
```

The final syntax follows what Bayān 0.5.3 accepts (closures capturing sendable values); the first task writes a
probe and adjusts names, not the semantics above.

## Risks & mitigations

- **Bayān 0.5.3 not pinned:** nothing but the probe and the docs can land until it is. Mitigation: ask for the pin
  first; meanwhile T0 runs the probes on 0.5.3 in `tmp/` without moving the pin.
- **Tier (a) does not exist yet** (probe above): R3's acceptance case is met by R2's report; board ask filed
  2026-12-12 for effect-restricted function types.
- **Wake from another thread:** whether `postEvent:atStart:` may be called off the main thread is checked against
  Apple's documentation and by a stress test in T1; if not, the wake uses a pipe watched by the timed wait.
- **Hang report "where":** a breadcrumb (handler name, frame phase), not a stack, until Bayān's watchdog work (027
  phase 2) gives stacks. Stated as such in the report.
- **CPU loop in a UI fiber starves the UI thread** (fibers never move threads): caught only by R2/R10 at run time.
- **Debugger detection** via `P_TRACED` is macOS-specific; other platforms get their own when they exist.
- **Untrusted input:** none new; the save helper writes only where the app asks and never follows a symlink for the
  temp file (`O_EXCL` on create).

## Coverage check

| R | Covered by |
|---|---|
| R1 | `loop.byn` commit timing from `NSEvent.timestamp`, budget measurement |
| R2 | `budget.byn`, `UiTest` failure |
| R3 | tiers (a) handler types + probe, (b) board asks, (c) budget + watchdog |
| R4 | `task.byn`, completion channel, per-frame drain, policies |
| R5 | UI-thread assert, sendable-only crossing (Bayān), moved collections |
| R6 | generations, scope liveness, cancel check before side effects, save helper |
| R7 | show-after delay status, busy look binding |
| R8 | `scope.byn`, critical tasks, `save.byn` with the filesystem list |
| R9 | virtualized list and text area, background loading |
| R10 | `watchdog.byn`, modal and debugger pause |
| R11 | fake scheduler + virtual clock |
| R12 | `trace.byn` |

Laws: L-a (every `UiTest` run fails on a budget report), L-b (invariant test: random starts, cancels, view removals
on the virtual clock; nothing superseded commits), L-c (assert plus a test that a mutation off the UI thread is
rejected).
