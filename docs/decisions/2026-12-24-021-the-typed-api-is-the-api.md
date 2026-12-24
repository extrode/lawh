# 021 — The typed API is the API; markup is not built

Date: 2026-12-24. Status: accepted by the rule fixed beforehand (spec 019, "The proof gate"; decisions 013 D1, 015 2b). The
owner may reopen it.

## Context

Two ways to write a screen were on the table: calls on a typed `View` (L1, built in 0.4) and a markup block the compiler
turns into them (L2, on paper in doc 023). Markup is a large piece of work in Bayān and one more thing to learn, so the
spec said what it must bring **before** either port was written: at least 30% fewer lines on **both** screens, two kinds of
mistake turned into compile errors, and no more allocations than L1. Missing one means L1 is the API.

## Found

| | Dalil's batch rename | Midad's find in files |
|---|---|---|
| Same behavior as the app's own code, one key script | yes | yes |
| Lines, L1 → L2 | 317 → 280, **12% fewer** | 263 → 216, **18% fewer** |
| Allocations, L1 against lowered L2 | equal | equal |
| An allocating binding is a compile error in L2 | yes | — |
| A stale handle is a compile error in L2 | only its declaration | — |

- Markup does shorten the part that makes and shows controls (by 40% in one, by 60% in the other), but that is a quarter to a
  third of a screen. The rest is the screen's logic, the same either way.
- L1 gave the same log and pictures as the app's own code in both ports.
- A third of what markup saved in Midad's port was one missing thing in L1: a class where a control is made.

Numbers and methods: `benchmarks/2026-12-24-app-api-proof-dalil.md`, `…-midad.md`.

## Decision

- L1 is the API. No markup in Lawh, and no ask to Bayān for it. It leaves the roadmap, after 1.0 too.
- The work goes into what the ports found awkward in L1 (spec 019 R7c, R16b and `work/todo.md`).
- The paper versions stay in `examples/`, so the question can be asked again with the same files.
