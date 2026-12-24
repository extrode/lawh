# 017 — The handler budget counts cycles at full speed on macOS

Date: 2026-12-22. Status: accepted (agent session, owner may revisit). Amends 005. Spec 013 R2.

## Context

005 charges a handler the UI thread's CPU time, so waiting for a core is free. Tests still failed on a busy Mac at
12–15 ms (Dalil's board ask, 2026-12-22). Measured on an M1 Max, a fixed loop on this thread:

| | CPU time | cycles | clock |
|---|---|---|---|
| load ~12 | 3.75–4.1 ms | 10.0 M | 2.45–2.68 GHz |
| background cores | 5.0–5.5 ms | 10.3 M | 1.9–2.1 GHz |
| full speed | 3.1 ms (computed) | 10.0 M | 3.2 GHz |

The work is the same; the clock is lower. Contested caches add more for memory-heavy work, in cycles too.

## Decision

- A span is charged the smaller of its CPU time and its cycles at 3.2 GHz, the full speed of an M1.
- The limit stays 12 ms. Off macOS the charge is still CPU time.
- Cycles come from `proc_pid_rusage`, a public call (0.6 µs). It counts the whole process, so work on other threads can
  only bring the charge back up to CPU time.
- A test that wants a slow handler calls `HandlerBudget.spin(ms)`; a loop on `cpuNow()` may be charged less than it ran.

## Consequences

- Never stricter than before, and as strict on an idle Mac.
- Cache contention still counts, so a handler close to the limit can still fail on a busy Mac.

## Measured

Dalil's suite (627 tests, `--jobs 8`), the same source on Lawh 83575504 and with this change, in turns:

| | budget failures, first run | five runs beside 8 busy loops (load 44–82) |
|---|---|---|
| before | 41 | 17, 9, 4, 13, 15 |
| after | 4 | 0, 0, 0, 0, 0 |
