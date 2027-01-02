# 013 — A UI that never blocks
Status: approved (owner, 2026-12-12)
Created: 2026-12-12

Inputs:
- Owner requirement 2026-12-12: "UI should never be locked on the user … processes on UI level should always run
  async or on the fiber and pass to a non-UI thread … set the right culture so apps built on Lawh follow the same
  convention and end up being great apps." Recorded in `work/todo.md`.
- Bayān's concurrency as of v0.5.3, from the Bayān session 2026-12-12:
  - Built: fibers with scopes and cancellation, channels, and a compute pool whose results return to the parent's
    thread. Effects (`uses suspend`, `fs`, `net`, …) are checked at compile time.
  - Not built: blocking-call markers for C calls, a fiber watchdog.
  - Fibers never move between threads, so a long CPU loop on the UI thread starves it.
- Neon critiques `tmp/l10n/013-spec-neon-think1.out` and `-neon-think2.out` (revision 2 takes their agreed points).

## The rule, stated precisely
The UI thread never **blocks** and never runs **unbounded work**. Cheap UI work stays on it: handling an event,
changing state, laying out and drawing. That is how AppKit, UIKit, WinUI and Flutter work, and moving it elsewhere
would add delay and ordering bugs.

What must not happen on the UI thread:
- Waiting that holds the OS thread: synchronous file or network I/O, process waits, locks, sleeps, blocking C calls.
- CPU work whose length grows with the data, such as sorting 100,000 items.

Waiting that only parks a fiber is allowed, because the window keeps answering while that fiber waits. Heavy CPU work
goes to the compute pool.

## Problem
Every Lawh event handler runs on the thread that draws the window. A handler that reads a large file, waits on the
network or loops over a big list freezes the window: no repaint, no typing, no close, and on macOS the spinning
cursor. Nothing in the kit stops it or reports it, and nothing gives an app a simple way to do slow work elsewhere and
show the result. Each app built on Lawh would discover this on its own, after its users do.

## Goals
- The window always answers: typing, scrolling, resizing, moving, closing and cancelling work while any amount of
  background work runs.
- Doing slow work off the UI thread and showing its result is one obvious, short pattern, shorter than doing it wrong.
- Blocking the UI is caught as early as possible, with the culprit named:
  - at build time, where Bayān can express it;
  - in development builds and UI tests, otherwise.

## Non-goals
- A general job system or a scheduler for server workloads.
- Making the kit's own drawing multi-threaded (a later performance spec may).
- Preventing a blocking C call inside an app's own code before Bayān marks blocking C calls (its phase 3). That case
  is detected and reported, not prevented.
- App-wide quality rules (localization, accessibility, keyboard, direction, OS settings): spec 014, app rules. This
  spec contributes its responsiveness rules to it.

## User stories
- As an app developer, I load a folder of 100,000 files on a button press. The button shows pressed at once. A
  progress indicator appears only if loading takes noticeably long. I can cancel or close the window meanwhile.
- As an app developer, I type in a search box. Each keystroke replaces the previous search, and an old result never
  overwrites a newer one.
- As an app developer, a submit button ignores a second press while its request runs, with no code of mine.
- As an app developer, if I put a file read straight in a click handler, the build tells me (or my first test run
  does), naming the handler and how to fix it.
- As a user, I close a window while it is busy and it closes at once. Nothing crashes. A save that was under way
  either finishes or leaves the old file intact.
- As a tester, the UI suite runs background work and timers deterministically on a virtual clock, so a test never
  flakes on timing and never sleeps.

## Requirements
- R1 **Input-to-commit budget.**
  - Every input's first visual response (pressed state, caret move, focus change) is laid out, drawn and handed to
    the OS compositor within a fixed fraction of the display's frame interval.
  - The time is measured from when the OS delivers the input.
  - The fraction is set by measuring first on the reference machine.
- R2 **Handler budget.**
  - A UI handler that runs past its budget is reported in development builds, with the handler's name, its duration
    and where it was stuck.
  - It fails the UI test that triggered it.
  - The budget is below R1's fraction, and R10's hang threshold is above it.
- R3 **No blocking on the UI thread.** In the sense of "The rule" above. Enforcement comes in three tiers, each named
  in the plan:
  - (a) Build time, now: UI handler types declare no blocking effects. Blocking waits (sync `fs`, `net`, `process`,
    a `Mutex` wait) are rejected where Bayān's effects can express it.
  - (b) Build time, later: gaps waiting on Bayān features, each a board ask, for example "this callback must not
    block" and blocking C calls.
  - (c) Run time: R2 and R10 catch what (a) and (b) cannot see, including CPU loops.
- R4 **Background work.** From UI code, one call starts a task.
  - **Where it runs:** I/O work runs as a fiber; CPU work runs on the compute pool.
  - **What comes back:** its result, error and cancellation always arrive on the UI thread and are never lost.
    Progress is combined, newest value wins, and reaches the UI at most once per frame.
  - **Status:** the task exposes one observable status: idle, running (shown after a delay), succeeded, failed,
    cancelled. A control can bind its busy look to it with no extra state.
  - **What happens on a repeat start:** each task names a policy for being started again while running:
    - replace: cancel the previous one (search);
    - drop: ignore the new one (submit);
    - queue: run in order (ordered changes);
    - concurrent: run side by side.
- R5 **Ownership and data crossing.**
  - The UI tree and controls change only on the UI thread. A change from elsewhere is rejected at build time where
    possible, at run time otherwise.
  - Data passed to or returned from off-thread work is immutable, moved or copied, never shared mutable state.
  - A large collection moves at constant cost.
- R6 **No stale results.**
  - A result for a view that no longer exists, or for a request a newer one replaced, is dropped, never applied.
  - Cancelled work checks for cancellation before committing any side effect (a cache write, a file).
  - Requests carry increasing generation numbers per task, so "newer" is well defined.
- R7 **Busy without blocking.**
  - Long work shows progress only after a short delay, so fast work causes no flicker.
  - While it runs, everything not depending on it stays usable, and cancel is always reachable.
- R8 **Scopes and closing.** Tasks belong to a scope: view, window or app.
  - Closing a view cancels its view tasks.
  - Closing a window cancels its window and view tasks.
  - A task marked critical (a save) is not cancelled. Closing its window waits for it, with a standard progress sheet.
    Quitting the app holds until it finishes, with the OS's standard "app is busy" behaviour. Interim (owner, 2026-12-13):
    until the AppKit callbacks land (P8), the quit is cancelled, the window's own progress sheet shows, and the app quits
    when the save ends; at logout or shutdown macOS reports that the app cancelled.
  - Saving a document through the kit's save helper writes a temporary file beside the target, flushes it and
    replaces the target atomically. A cancelled or failed save leaves the old file. The plan names the filesystems
    where atomic replace is not possible and what happens there.
- R9 **The kit holds its own budgets.**
  - Collection controls (list, table, tree) and long-text controls build only what is visible.
  - Each meets R1 and R2 with 100,000 rows or 1 MB of text, for these actions: first show, a burst of scrolling,
    typing, selection and resize.
  - Each can load its data in the background without blocking.
- R10 **Hang report.**
  - If the UI thread does not return to its event loop within the hang threshold, development builds report where it
    was stuck. The UI test framework fails the test.
  - The report is diagnostic only: it never kills or unwinds a stuck thread.
  - It pauses while the OS runs its own modal loop (a menu tracking, a native panel) and while a debugger is attached.
- R11 **Deterministic tests.** Under the UI test framework, background tasks run on a test scheduler and timers on a
  virtual clock. The test advances both explicitly, so ordering, delays and cancellation are tested in zero wall-clock
  time.
- R12 **Frame trace.** Development and test builds can record, per frame:
  - input received;
  - each handler, with its duration;
  - style, layout and paint;
  - commit.
  
  "Many small costs" slowdowns are then visible, not only single slow handlers.
- R13 **Work that sees its cancel** (amends R4, R6; Dalil's ask, 2026-12-20). Work that must undo what it did
  (a file op rolling back) has to know it was cancelled and report what it did.
  - The work reads its job's cancel as `progress.isCancelled`: one atomic load of the job's `CancelSource`, no
    allocation, the same on a fiber (`serve`) and on the compute pool (`serveCompute`). It is set by `Task.cancel`,
    a `replace` start and a scope's close (R8); a critical job is never cancelled by either, so it sees only a
    `Task.cancel`. A `replace` start that meets a critical job waits for it.
  - Opt-in, per job: `deliverCancelled = true` before `start` (a queued input reads it when `take` launches it).
    Such a job is not cut short: it runs until its work returns (on a fiber its waits are no longer cancel points,
    so it polls the flag). A live one comes back from `take`, `cancelled` false. One that was cancelled, replaced or
    closed comes back from `takeCancelled()` instead, never from `take`, with `TaskDone.cancelled` set and `value`
    being what the work returned (null: nothing). `cancelled` does not say how much was done: a job cancelled after
    it finished did everything, so the value must carry what was done and undone. Status goes `.cancelled` as
    before. A bound one holds its scope (`holding`) until taken, by `take` or `takeCancelled`, as a critical job
    does, so a closing window waits for the rollback; a close still cancels it. Default off: a cancelled job's
    result is dropped, as before. Law L032 holds unchanged for `take`; the reports are its stated exception, never a
    result to apply.
  - Liveness: a delivering job on a fiber has no cancel points, so work that never polls `isCancelled` holds a
    closing window (behind the busy sheet) until it ends on its own.
  - Progress may carry a total: `report(done, total: n)` (0 or `report(done)`: none). The UI reads the total of
    the newest value `progress()` returned as `progressTotal`. The value and the total are two atomics: a total that
    changes mid-run can meet the value reported just before it for one frame.

## Acceptance criteria
- R2/R10: given a click handler that loops for 500 ms, then the UI test fails naming the handler and the duration.
- R3: given a click handler that reads a file synchronously, the build fails if tier (a) covers it, and the message
  says how to move the read to a task. Otherwise the R2 report names it. The plan lists which case applies.
- R4/R6: given a search box with a replace-policy task taking 200 ms per keystroke, when "abc" is typed in 50 ms,
  then exactly one result ("abc") is applied and two tasks were cancelled before committing anything.
- R4: given a task reporting progress 100,000 times, then the UI receives at most one progress update per frame.
- R7: given work taking 50 ms, then no progress indicator appears. Given 2 s, it appears after the delay, and the
  window still resizes and closes.
- R8: given a critical save in progress, when the window closes, then the file is the old content or the new content,
  never partial, and the window closes after the save ends.
- R9: given a list of 100,000 rows, first show, a scroll burst, typing and resize each stay within the R1 budget.
- R13: given a work loop that checks its cancel and a task with `deliverCancelled`, when it is cancelled mid-run,
  then its result is handed out by `takeCancelled`, marked cancelled, and never by `take`; without the option it is
  dropped; a critical job never sees one.
- R11: given a 2 s task under the test scheduler, the test finishes in under 100 ms of wall time.

## Law candidates
- L-a For every UI test run, no UI handler in the kit exceeds its budget (R2).
- L-b After any sequence of starts, cancels and view removals, nothing a superseded or orphaned task produced is
  committed: neither UI state nor side effects (R6).
- L-c For every change to the UI tree, it happens on the UI thread (R5).

## Open questions
- Can Bayān declare that a callback parameter must not block or must not suspend? Today a function-typed parameter
  with no `uses` accepts any effects (Bayān session, 2026-12-12). This decides how much of R3 tier (a) exists; the
  gap is a board ask.
- How does Bayān's fiber event loop run on the macOS main thread alongside AppKit's run loop, so a fiber can suspend
  on the UI thread without stalling event delivery? Decided in the plan, possibly with Bayān.
- Until Bayān marks blocking C calls: do Lawh's own FFI wrappers declare an effect for calls that can block?
- Budgets (R1 fraction, R2, R7 delay, R10 threshold): measure first, per the standing decision. Only the ordering is
  fixed here: R2 < R1 < R10.
