# 018 — On Windows the handler budget counts cycles, and the suite is a release gate

Date: 2026-12-23. Status: accepted (agent session, owner may revisit). Amends 005 and 017. Spec 013 R2.

## Context

The headless suite did not link on Windows, so 0.3.0 shipped with no Windows run. Once it did link, about 25 tests failed with
`budget frame 15ms`: Windows' thread CPU clock moves only every 15.6 ms, so one tick is over the 12 ms limit however
short the handler was, and a slow one can read 0.

## Decision

- On Windows a span is charged its thread's cycles (`QueryThreadCycleTime`) at 3.2 GHz, never the CPU clock. The counter
  runs at the processor's fixed rate, so a slower processor is judged somewhat more leniently.
- `scripts/windows-check.sh` runs the whole suite on a Windows x64 host over ssh; `release-check.sh` calls it for every
  release.
- The seven tests that start a second worker thread return at once on Windows until Bayān supports that there (its
  spec 027, phase 2).

## Measured

wlt1, Windows 10.0.26300, 16 processors: 2,912 tests pass in 85 s.
