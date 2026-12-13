---
id: L031
title: No kit UI handler exceeds its budget in any UI test run
status: enacted
enacted: 2026-12-13
kind: invariant
scope: src/kit/ui/
---

## Statement
For every UI test run, every UI handler in the kit (input handling, layout, drawing and commit of a frame) finishes
within the handler budget that spec 013 R2 measures on the reference machine. A handler over budget is reported with
its name, its duration and where it was stuck, and the test that triggered it fails (spec 013 L-a; R2).

## Counterexample looks like
A UI test clicks a button whose kit press handler runs for 500 ms; the test passes, or fails without naming the
handler and its duration.
