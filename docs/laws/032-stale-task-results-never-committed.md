---
id: L032
title: Nothing a superseded or orphaned task produced is ever committed
status: enacted
enacted: 2026-12-13
kind: invariant
scope: src/kit/
---

## Statement
After any sequence of task starts, cancels and view removals, nothing produced by a task that a newer request
replaced, or whose view, window or scope was closed, is committed: no change to UI state and no side effect (a cache
write, a file). Only the newest request's result for a live view is applied (spec 013 L-b; R6, R8).

## Counterexample looks like
"abc" is typed in 50 ms into a search box whose replace-policy task takes 200 ms per keystroke, and the "ab" result is
shown for a frame, or the "a" task writes its result to the cache after it was cancelled.
