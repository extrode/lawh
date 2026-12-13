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
After any sequence of task starts, cancels and view removals, nothing produced by a task that a newer request
replaced, or whose view, window or scope was closed, is committed: no change to UI state and no side effect (a cache
write, a file). Only the newest request's result for a live view is applied (spec 013 L-b; R6, R8).

## Counterexample looks like
"abc" is typed in 50 ms into a search box whose replace-policy task takes 200 ms per keystroke, and the "ab" result is
shown for a frame, or the "a" task writes its result to the cache after it was cancelled.

## Proof notes
"No side effect" is read as: the app commits (changes UI state, writes a cache) only from what `Task.take()` returns, and app work functions are pure (their effects happen on `take()`). So L032 holds when `take()` never returns a result from a job that was (a) replaced by a newer start under `.replace`, including one that finished but was not yet taken, (b) cancelled by `cancel()`, including one that finished but was not yet taken, or (c) started in, still running in, or finished but not yet taken from a closed view, window or app scope bound with `critical: false` (`critical: true` jobs outlive the close by design).

The proof is a reference model in the test (live = not cancelled, replaced or closed before `take` drained it), run over 60 seeds x 40 steps x 4 policies, plus the search-box counterexample, a replaced-but-finished job, a cancelled-but-finished job and a view closed under finished, running and later-started jobs. Each take is compared exactly with the model's batch, `dropped` with the model's count, and the committed list with the expected list.

Mutations in `Task.take()`:
- Deleted the `.replace` stale-generation drop: failed `L032: policy replace seed 1 step 15 (...): take returned 1 results, the model has 0` and `a replaced job that finished before the newer start is dropped when taken` (`first == 0`). The counterexample test passes, since its replaced jobs are cancelled mid-sleep and dropped by `wasCancelled`.
- `byScope = false`: failed `L032: policy replace seed 51 step 17 (... close view): take returned 1 results, the model has 0` and `a job whose view closes mid-run ...` (`count == 0`).
- Dropped `|| d.generation <= cancelledThrough` from `wasCancelled`: failed `L032: policy replace seed 3 step 27 (...)` and `a cancel after the job finished and before take drops it` (`count == 0`).
