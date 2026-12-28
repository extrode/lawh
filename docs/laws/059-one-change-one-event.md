---
id: L059
title: One change posts one event
status: proposed
kind: invariant
scope: src/kit/ui/control/
proof: tests/control-fuzz.test.byn
check: bash scripts/check-law.sh L059
---

## Statement
Each input posts at most one `change` per control, and one exactly when the value read after it differs from the one
before. A setter posts none (spec 020, law LB).

## Counterexample looks like
A date field holds the typed draft 7 for the day; Up takes the draft and steps it, and posts two `change` events, the
first with a value nobody saw.

## Proof notes
The fuzz of L058 with 12 other seeds; for each control a key that must change it; the counterexample above, which the
fuzz found in `date.byn` on 2026-12-26.
