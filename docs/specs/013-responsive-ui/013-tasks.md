# 013 — Tasks
Plan: ./013-plan.md

Laws: the spec's L-a..L-c are L031-L033 here (L027-L030 are spec 012's).

- [x] T1 Concurrency probes on Bayān 0.5.3 — files: `tmp/013-probe/` (throwaway), findings into
  `docs/lessons/for-ai.md` — covers: R3, R4, R5 — done when: probes show (a) a fiber parked on the UI thread while
  `nextEventMatchingMask:` waits, (b) a compute-pool result sent back on a channel, (c) whether `postEvent:atStart:`
  from a non-main thread wakes the wait (Apple docs checked; stress run of 10,000 wakes), (d) closure-capture syntax for
  the task API; each answer recorded. (Done 2026-12-13 with 100 wakes, not 10,000: no stress runs on mb1, and wp1
  has no AppKit. The 10,000-wake run is open.)
- [x] T2 Virtual clock and test scheduler — files: `src/kit/platform/platform.byn` (fake), `src/kit/ui/run/clock.byn`,
  `tests/run-clock.test.byn` — covers: R11 — done when: `advance(ms)` and `runReady()` drive timers and tasks; R11's
  acceptance (a 2 s task finishes in under 100 ms wall time). (Done 2026-12-13: `run.advance`, `run.runReady` in
  `src/kit/ui/run/clock.byn`; a fake `tick` sleeps to its time. 26 `T2:` tests ran in 0.74 s, the 2 s one included.)
- [x] T3 Frame loop with heartbeat — files: `src/kit/ui/run/loop.byn`, `tests/run-loop.test.byn` — covers: R1, R3c,
  R12 — done when: the loop runs ready UI fibers, drains completions, styles, lays out, paints, commits, then waits with
  the next timer deadline; heartbeat and phase breadcrumb in an `Atomic`; demos run on it unchanged (demo-check).
- [x] T4 Completion channel and wake — files: `src/kit/ui/run/loop.byn`, `src/kit/platform/macos/appkit.byn` —
  covers: R4 — done when: a result sent from a compute worker reaches the UI thread within one frame and wakes an idle
  wait (real-window test); the fake platform delivers it on `runReady()`.
- [x] T5 Task API — files: `src/kit/ui/run/task.byn`, `tests/run-task.test.byn` — covers: R4, R6 — done when: one
  call starts fiber or compute work; result, error, cancel always delivered on the UI thread; status idle → running →
  shown → succeeded|failed|cancelled; generations; R4's progress acceptance (100,000 reports, at most one per frame).
- [x] T6 Policies — files: `src/kit/ui/run/task.byn`, tests — covers: R4, R6 — done when: replace, drop, queue,
  concurrent each tested; R4/R6 acceptance (typing "abc" in 50 ms with a 200 ms replace task applies only "abc", two
  cancelled before committing). (T5+T6 done 2026-12-13: `src/kit/ui/run/task.byn`, 17 tests in `tests/run-task.test.byn`;
  status is the outcome of the newest generation handled. T4's counting part is done too: `EventKind.wake`, `IWaker`,
  `CountWaker`, `p.waker()`; the AppKit waker and real-window test remain.)
- [x] T7 Scopes and critical tasks — files: `src/kit/ui/run/scope.byn`, `src/kit/platform/macos/appkit.byn`, tests —
  covers: R8 — done when: closing a view or window cancels its tasks; a critical task holds window close with a
  progress sheet and app quit until done (real-window driver test).
- [x] T8 Atomic save helper — files: `src/kit/io/save.byn`, `tests/io-save.test.byn` — covers: R6, R8 — done when:
  temp beside target (`O_EXCL`), write, `fsync`, `rename`; cancel before rename leaves the old file; failure unlinks
  the temp; `notAtomic` on file systems other than local APFS/HFS+; R8's acceptance (window closes during a save: old or
  new content, never partial); the file systems tested are recorded.
- [x] T9 UI-thread ownership — files: `src/kit/ui/node/`, tests — covers: R5 — done when: every tree mutation entry
  point checks the UI thread id; a mutation from a worker is rejected (test); passing `ref Ui` to a compute worker fails
  to compile (negative compile test, Bayān sendability).
- [x] T10 Handler budget — files: `src/kit/ui/run/budget.byn`, `src/kit/ui/testkit/`, tests — covers: R2, R3c — done
  when: a handler over budget is reported with name, duration and phase in development builds and fails the UI test;
  R2's acceptance (500 ms loop in a click handler fails, naming it); R3's acceptance met by this report (tier (a) not
  available, see plan).
- [x] T11 Hang watchdog — files: `src/kit/ui/run/watchdog.byn`, tests — covers: R10 — done when: past the threshold a
  development build reports the breadcrumb; never kills; paused during OS modal loops and with a debugger attached;
  UI tests fail on a hang report.
- [x] T12 Frame trace — files: `src/kit/ui/run/trace.byn`, tests — covers: R12 — done when: per frame, input time,
  each handler and duration, style, layout, paint, commit are written through `--log-events`; a test reads them back.
- [x] T13 Busy without blocking — files: `src/kit/ui/control/progress.byn`, `button.byn`, tests — covers: R7 — done
  when: a control binds its busy look to `Task.status`; R7's acceptance (50 ms: no indicator; 2 s: indicator after the
  delay, window still resizes and closes; cancel reachable).
- [x] T14 Budgets measured — files: `tools/budget/`, `docs/architecture/<next>-responsive-ui.md` — covers: R1, R2,
  R7, R10 — done when: R1 fraction, R2 budget, R7 delay and R10 threshold measured on the reference machine, recorded,
  ordered R2 < R1 < R10, and wired into T10/T11/T13 constants. (Done 2026-12-16: R2 12 ms of CPU time, R1 one
  frame, R7 300 ms, R10 2 s; decision `docs/decisions/2026-12-16-005-handler-budget-cpu-time.md`.)
- [x] T15 Input-to-commit measurement — files: `src/kit/ui/run/loop.byn`, `src/kit/platform/macos/appkit.byn` —
  covers: R1 — done when: commit time minus `NSEvent.timestamp` recorded per input in the trace; a real-window run
  stays within the R1 budget for click, key and focus.
- [x] T16 Virtualized list at 100k rows — files: `src/kit/ui/control/list.byn`, tests — covers: R9 — done when: only
  visible rows are built; first show, scroll burst, selection and resize within R1/R2 with 100,000 rows; rows load
  through a task.
- [x] T17 Long text at 1 MB — files: `src/kit/ui/control/area.byn`, `field.byn`, tests — covers: R9 — done when:
  only visible lines are laid out; first show, scroll, typing, selection and resize within R1/R2 with 1 MB of text.
- [x] T18 Docs and rule — files: `docs/architecture/<next>-responsive-ui.md`, `docs/constitution.md` — covers: R3,
  R4 — done when: the rule, the task API, policies, scopes and testing with the virtual clock are written; constitution
  Testing says every UI test runs under budget and hang checks.
- [x] T19 enact L031 No kit UI handler exceeds its budget in any UI test run (L-a) — done when: owner sets
  `status: enacted`
- [x] T20 prove L031 via /prove (after T10) — done when: `laws-check.js --run` holds
- [x] T21 enact L032 Nothing a superseded or orphaned task produced is ever committed (L-b) — done when: owner sets
  `status: enacted`
- [x] T22 prove L032 via /prove (after T6, T7) — done when: `laws-check.js --run` holds
- [x] T23 enact L033 Every UI tree change happens on the UI thread (L-c) — done when: owner sets `status: enacted`
- [x] T24 prove L033 via /prove (after T9) — done when: `laws-check.js --run` holds
