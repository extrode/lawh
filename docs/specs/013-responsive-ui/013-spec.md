# 013 — A UI that never blocks
Status: draft
Created: 2026-12-12

Inputs: owner requirement 2026-12-12 ("UI should never be locked on the user … processes on UI level should always
run async or on the fiber and pass to a non-UI thread … set the right culture so apps built on Lawh follow the same
convention and end up being great apps"). Recorded in `work/todo.md`. Bayān's concurrency as of v0.5.3, from the
Bayān session 2026-12-12: fibers with scopes and cancellation, channels, a compute pool whose results return to the
parent's thread, effects (`uses suspend`, `fs`, `net`, …) checked at compile time; not built yet: blocking-call
markers for C calls, a fiber watchdog.

## Problem
Every Lawh event handler runs on the thread that draws the window. A handler that reads a large file, waits on the
network or loops over a big list freezes the window: no repaint, no typing, no close, and on macOS the spinning
cursor. Nothing in the kit stops it or reports it, and nothing gives an app a simple way to do slow work elsewhere and
show the result. Each app built on Lawh would discover this on its own, after its users do.

## Goals
- The window always answers: typing, scrolling, resizing, moving, closing and cancelling work while any amount of
  background work runs.
- Doing slow work off the UI thread and showing its result is one obvious, short pattern, shorter than doing it wrong.
- Blocking the UI is caught as early as possible: at build time where the language allows, in development and in UI
  tests otherwise, with the culprit named.
- A written set of Lawh app rules (responsiveness, localization, accessibility, keyboard, direction, OS settings),
  each enforced by a test, a law or a build check, so apps built on Lawh are great by default.

## Non-goals
- A general job system or a scheduler for server workloads.
- Making the kit's own drawing multi-threaded (a later performance spec may).
- Guaranteeing responsiveness while a C library call blocks inside an app's own code before Bayān marks blocking C
  calls; that case is detected and reported, not prevented.

## User stories
- As an app developer, I load a folder of 100,000 files on a button press; the button shows pressed at once, a
  progress indicator appears only if loading takes noticeably long, and I can cancel or close the window meanwhile.
- As an app developer, I type in a search box; each keystroke cancels the previous search, and an old result never
  overwrites a newer one.
- As an app developer, if I put a file read straight in a click handler, the build or my first test run tells me
  which handler and how to fix it.
- As a user, I close a window while it is busy; it closes at once, nothing crashes and nothing is half-written.
- As a tester, the UI suite runs background work deterministically, so a test never flakes on timing.

## Requirements
- R1 **Feedback budget.** Every input gets its first visual response (pressed state, caret move, focus change) within
  one frame of the display; numbers are measured first on the reference machine, then fixed in the plan.
- R2 **Handler budget.** A UI handler that runs longer than its budget is reported in development builds (handler
  name, duration, where it was stuck) and fails the UI test that triggered it.
- R3 **No blocking on the UI thread.** A UI handler cannot wait on files, network, processes, timers, channels or
  locks. This is rejected at build time wherever the language can express it; a blocking call it cannot see (a C
  call) is detected at run time by the hang reporter of R10.
- R4 **Background work.** From UI code, one call starts work off the UI thread with its inputs; its result, its
  progress updates and its error all arrive back on the UI thread, never lost. The work can be cancelled by the user,
  by the code that started it, or automatically when the view that owns it goes away.
- R5 **UI ownership.** The UI tree and controls are changed only from the UI thread; an attempt from elsewhere is
  rejected at build time where possible, and at run time otherwise.
- R6 **No stale results.** A result for a view that no longer exists, or for a request a newer one replaced, is
  dropped, never applied.
- R7 **Busy without blocking.** Long work shows progress only after a short delay (no flicker for fast work); while it
  runs, everything not depending on it stays usable, and cancel is always reachable.
- R8 **Close while busy.** Closing a window or quitting during background work cancels the work, closes without
  waiting on it beyond a short bound, and never leaves a half-written file the work was saving.
- R9 **The kit holds its own budgets.** Every built-in control meets R1 and R2 with large content (lists of 100,000
  rows, long text), proven by UI tests.
- R10 **Hang report.** If the UI thread does not return to its event loop within a threshold, development builds
  report it with where it was stuck, and the UI test framework fails the test.
- R11 **Deterministic tests.** Under the UI test framework, background work can run on a test scheduler that the test
  steps explicitly, so ordering and cancellation are tested without sleeps.
- R12 **App rules.** A Lawh app guidelines document lists the rules (this spec, localization 012, accessibility,
  keyboard access, right-to-left, honouring OS settings such as dark mode, reduced motion and text size), each with
  the test, law or build check that enforces it. New-app templates start with all of them in force.

## Acceptance criteria
- R2/R10: given a click handler that sleeps 500 ms, then the UI test fails naming the handler and the duration.
- R3: given a click handler that reads a file directly, then the build fails (or, for a C call, the hang report
  names it), and the message says how to move the read off the UI thread.
- R4/R6: given a search box with a 200 ms search per keystroke, when "abc" is typed in 50 ms, then exactly one result
  ("abc") is applied and two searches were cancelled.
- R7: given work taking 50 ms, then no progress indicator appears; given 2 s, it appears after the delay and the
  window still resizes and closes.
- R8: given a save in progress, when the window closes, then the file is either the old content or the new content,
  never partial.
- R9: given a list of 100,000 rows, scrolling and typing stay within the R1 budget.

## Law candidates
- L-a For every UI test run, no UI handler in the kit exceeds its budget (R2).
- L-b After any sequence of starts, cancels and view removals, no background result is applied to a view that was
  removed or a request that was superseded (R6).
- L-c For every change to the UI tree, it happens on the UI thread (R5).

## Open questions
- Can Bayān declare that a callback parameter must not suspend or do I/O? Today a function-typed parameter with no
  `uses` accepts any effects (Bayān session, 2026-12-12). If not, R3's build-time half needs an ask on the board.
- Until Bayān marks blocking C calls (its phase 3), R3 relies on R10 for C calls; the plan decides whether Lawh's own
  FFI wrappers declare an effect for calls that can block.
- Budgets (R1, R2, R7 delay, R8 bound, R10 threshold): measure first, per the standing decision.
