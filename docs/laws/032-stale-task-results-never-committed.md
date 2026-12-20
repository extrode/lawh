---
id: L032
title: Nothing a superseded or orphaned task produced is ever committed
status: enacted
enacted: 2026-12-13
kind: invariant
scope: src/kit/
proof: tests/laws-responsive.test.byn
check: bash scripts/check-law.sh L032
---

## Statement
After any sequence of task starts, cancels and view removals, nothing produced by a job that a newer request replaced,
that was cancelled, or whose view, window or scope was closed (critical jobs excepted) is committed: `Task.take()` never
returns it, so it changes no UI state and causes no cache or file write by the app. Only the newest request's result
for a live view is applied (spec 013 L-b; R6, R8). One exception is opt-in per job: a job launched while
`deliverCancelled` is set runs to its end after it is replaced, cancelled or closed, and what it returns comes back
apart from the results (`takeCancelled()`), always marked `cancelled`, as a report of what the work did and undid.
Undoing its own side effects is that work's duty; the report is never a result.

## Counterexample looks like
"abc" is typed in 50 ms into a search box whose replace-policy task takes 200 ms per keystroke, and the "ab" result is
shown for a frame, or the "a" task writes its result to the cache after it was cancelled.

## Proof notes
"Committed" is read as: the app commits (changes UI state, writes a cache or file) only from what `Task.take()` returns, and app work launched without `deliverCancelled` is pure (its effects happen on `take()`). Work launched with `deliverCancelled` is not assumed pure: it exists for work that writes (a file op rolling back, spec 013 R13) and must undo its own effects; the law then only claims that its result never comes back from `take()`, and that it does come back, marked, from `takeCancelled()`. So L032 holds when `take()` never returns a result from a job that was (a) replaced by a newer start under `.replace`, including one that finished but was not yet taken, (b) cancelled by `cancel()`, including one that finished but was not yet taken, or (c) started in, still running in, or finished but not yet taken from a closed view, window or app scope bound with `critical: false` (`critical: true` jobs outlive the close by design).

The proof is a reference model in the test (live = not cancelled, replaced or closed before `take` drained it), run over 60 seeds x 40 steps x 4 policies, plus the search-box counterexample, a replaced-but-finished job, a cancelled-but-finished job and a view closed under finished, running and later-started jobs. Each take is compared exactly with the model's batch, `dropped` with the model's count, and the committed list with the expected list.

Mutations in `Task.take()`:
- Deleted the `.replace` stale-generation drop: failed `L032: policy replace seed 1 step 15 (...): take returned 1 results, the model has 0` and `a replaced job that finished before the newer start is dropped when taken` (`first == 0`). The counterexample test passes, since its replaced jobs are cancelled mid-sleep and dropped by `wasCancelled`.
- `byScope = false`: failed `L032: policy replace seed 51 step 17 (... close view): take returned 1 results, the model has 0` and `a job whose view closes mid-run ...` (`count == 0`).
- Dropped `|| d.generation <= cancelledThrough` from `wasCancelled`: failed `L032: policy replace seed 3 step 27 (...)` and `a cancel after the job finished and before take drops it` (`count == 0`).

The deliverCancelled exception (2026-12-20) adds to the model a deliver bit per job, drawn before each start (a queued input takes the flag when `take` launches it), over the same 60 seeds x 40 steps x 4 policies, on `serve` (fiber, `slowUpper`) and on `serveCompute` (`LrUpper`). Each take asserts: `take()` equals the model's live batch, none marked; `takeCancelled()` equals the model's dead-and-finished delivering jobs in finish order, all marked; `dropped` equals the dead non-delivering count; the view holds exactly while a delivering job is not taken, and no scope holds after the flush. Fixed cases: a delivering job replaced after it finished (fiber and compute), cancelled after it finished, closed after it finished and started after the close (the window holds until `takeCancelled`), the flag flipped after launch, a queued launch with the flag changed, and `stop` then a failed replace start.

Mutations for the exception, in `Task.take()` (each run with `--only L032 --only TC:`, then reverted):
- Deleted `|| (deliver && flagged)` from `wasCancelled` (the only guard for a delivering job replaced after it finished; it survived the tests before 2026-12-20): failed `L032: policy replace seed 3 step 40 (...): takeCancelled returned 0 reports, the model has 1`, the compute run at `seed 1 step 15`, and both `a delivering job replaced after it finished ...` cases.
- `byScope` false for delivering jobs (`&& !running[i].deliver`): survived, and is equivalent: every path that marks a job closed (`TaskScope.close`, `cancelJob`, a launch into a closed scope) also cancels its source, so `(deliver && flagged)` already catches it. Kept for non-delivering jobs, where `byScope = false` fails as above.
- Dropped `|| d.generation <= cancelledThrough`: failed `L032: policy replace seed 3 step 27 (...): take returned 1 results, the model has 0` (plain and delivering runs), the compute run at `seed 1 step 19`, and `a cancel after the job finished and before take drops it`.
- Routed a cancelled delivering job into `take()`'s list instead of the reports: failed 14 tests: both delivering seeded runs (`seed 1 step 15 (...): takeCancelled returned 0 reports, the model has 3`), all seven fixed cases above, and the five `TC:` tests that cancel a delivering job.
