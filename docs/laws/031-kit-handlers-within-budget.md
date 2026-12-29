---
id: L031
title: No kit UI handler exceeds its budget in any UI test run
status: enacted
enacted: 2026-12-13
kind: invariant
scope: src/kit/ui/
proof: tests/laws-responsive.test.byn
check: bash scripts/check-law.sh L031 && bash scripts/check-budget-fail.sh
timeout: 900
---

## Statement
For every UI test run, every UI handler in the kit (input handling, layout, drawing and commit of a frame) finishes
within the handler budget that spec 013 R2 measures on the reference machine. A handler over budget is reported with
its name, its duration and where it was stuck, and the test that triggered it fails (spec 013 L-a; R2).

## Counterexample looks like
A UI test clicks a button whose kit press handler runs for 500 ms; the test passes, or fails without naming the
handler and its duration.

## Proof notes
Proof: 3 tests in tests/laws-responsive.test.byn (a seeded run of 10 seeds x 24 kit UI steps through `UiLoop`/`Ui.handle`/`Ui.frame` with no budget report; an over-budget click handler reported as `budget save button <ms>ms handler`, ms above the default limit; an over-budget frame reported as layout, draw and commit). Bayān tests cannot catch a panic, so "`UiTest.frames` fails the test on a budget report" is proved by `scripts/check-budget-fail.sh`, which `check:` runs after the tests. `budget.byn` has one reporting path (`HandlerBudget.end`) for input, layout, draw and commit. The seeded test cannot fail on clean code; it is the guard for the enforcement mutation.
Mutations (each restored from a .bak):
- `HandlerBudget.end` never reports (`return null if true || ...`): "a handler over budget is reported" failed (`assert reports.length == 1`) and "an over-budget frame phase is reported" failed (`assert reports.length == 3`).
- `handlerBudgetMs` 0: the seeded run failed with `L031: seed 1 step 1 over budget; steps: ...` naming the seed and steps, and the two tests above failed too.
- `UiTest.frames` without its budget panic: `check-budget-fail.sh` exited 1 (`over budget exit 0 without a failure naming budget save button`), so the `check:` command fails.
