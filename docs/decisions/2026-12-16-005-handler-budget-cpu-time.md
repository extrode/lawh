# 005 — Handler budget is charged CPU time, 12 ms

Date: 2026-12-16. Status: accepted (agent session, owner may revisit). Spec 013 R1, R2, R7, R10; task T14.

## Context

Spec 013 left the budget values to measurement and fixed only the order R2 < R1 < R10. The handler budget was a
provisional 50 ms on the monotonic wall clock. On a loaded host (`bayan test` with 8–10 jobs, load average 30–70)
the OS deschedules the test thread and a 4 ms frame reads 54–90 ms: L027 and T17 failed on `budget frame … commit`
lines that were not the kit's (review D8, `work/todo.md`). Measured costs (`docs/architecture/009-responsive-ui.md`,
T14 and T15): handlers under 0.5 ms, whole input-to-commit frames under 4 ms on the fake platform and p95 5.5 ms in
a real window, on the slowest host.

## Decision

- R2: a span is charged the UI thread's CPU time (`CLOCK_THREAD_CPUTIME_ID`), not wall time. The limit is
  **12 ms**, under one 60 Hz frame. `lastNs` (the latency trace) stays wall time.
- R1: input-to-commit within **one frame interval** (16.7 ms at 60 Hz), measured from the OS input timestamp
  (`scripts/driver-latency-macos.sh`).
- R10: hang threshold stays **2000 ms** of wall time (a blocked thread uses no CPU, so R10 is the wall-clock check).
- R7: busy indicator delay stays **300 ms**.

Order holds: R2 12 ms < R1 16.7 ms < R10 2000 ms.

## Consequences

- The suite no longer fails on host load: three full runs and two concurrent runs at load ~70 passed with no budget
  line, where the wall-clock budget failed twice in one run.
- A handler that blocks (sleeps, waits on a lock or a sync read) without using CPU is not an R2 report; R3's build-time
  effect checks and R10's wall-clock hang report cover it. A blocking wait of 12 ms–2 s in an app is not reported
  until Bayān can mark blocking calls (board ask, `uses` on function types).
- Test busy loops spin on `HandlerBudget.cpuNow()`, so a loop of N ms is charged at least N ms.
