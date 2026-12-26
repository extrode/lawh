---
id: L062
title: An accessibility action does what the key does
status: proposed
kind: property
scope: src/kit/ui/control/act.byn
proof: tests/control-ax-act.test.byn
check: bash scripts/check-law.sh L062
---

## Statement
An `ax` action leaves the control, and the events it posts, as the key that does the same (spec 020, law LE).

## Counterexample looks like
VoiceOver's increment moves a slider and posts no `change`; a press on a disabled item picks it.

## Proof notes
Two windows built the same: a key in one, the act in the other, then every control's value and count of events
compared. Random series over the buttons and choices on the three systems, over the gallery's slider and number, and
over the seven kinds that take a key and an act, in 12 locales.
