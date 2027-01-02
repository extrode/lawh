---
id: L063
title: Every tree keeps the rules
status: enacted
enacted: 2026-12-31
kind: invariant
scope: src/kit/platform/ax-rules.byn, src/kit/platform/platform.byn, src/kit/ui/testkit/fuzz.byn
proof: tests/platform-ax-rules.test.byn
check: bash scripts/check-law.sh L063
---

## Statement
After any run of input, each published accessibility tree passes `AxRules.all()` (rules X1–X12: names, valid and kept
focus, state, image descriptions, sound tree geometry, clear names, assistive acts, dialog containment, table headers
and row order, target sizes, and distinct sibling names), modulo declared `AxExcuse` entries whose unused entries
themselves fail (spec 023, law LA; R32, R33, R36, R37).

## Counterexample looks like
After a state change a control loses its name (X1), an enabled clickable control publishes no assistive act (X8), a
dialog opens while elements behind it remain exposed (X9), or a pointer target shrinks below 24 by 24 points without
room (X11).

## Proof notes
Enacted 2026-12-31:
- `tests/platform-ax-rules.test.byn`: covers all 12 rules in `AxRules.all()` (X1–X12) with a breaking and a passing
  tree each, fake host `ax-fault` emission, `AxExcuse` matching and unused-excuse failure (R32, R33), and the 5 ms
  budget on 1,000 elements (R37).
- `UiFuzz` (`src/kit/ui/testkit/fuzz.byn`, `uiFuzzRules`) and `tests/ui-fuzz.test.byn`: evaluates `AxRules.all()` after
  every step of live gallery fuzz runs and fails on unused excuses. The check runs the breaking and passing trees of
  each rule and 3 seeds of 40 steps; the 200 seeds x 100 steps are a `@nightly` test.
- `tests/driver-ax-audit.test.byn` and `scripts/release-check.sh`: runs `AxRules.all()` over live driver accessibility
  snapshots of the real gallery (R36).
