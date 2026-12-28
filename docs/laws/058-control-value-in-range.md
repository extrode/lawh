---
id: L058
title: A control's value stays in range
status: proposed
kind: invariant
scope: src/kit/ui/control/
proof: tests/control-fuzz.test.byn
check: bash scripts/check-law.sh L058
---

## Statement
After any series of keys, presses, drags, typing, accessibility actions and setters, the value of a slider or number
field is finite, in its range and on a step it can reach; a choice's index is -1 or that of an item; a date exists and
lies in its bounds (spec 020, law LA).

## Counterexample looks like
A slider from -3 to 8 by 2.5 that shows 8, which no step reaches; a date field that holds 31 February after its month
was stepped.

## Proof notes
`UiFuzz` sessions over every control that holds a value, on the three systems and four locales, 12 seeds (100 more
nightly); 1,000 random drags of a slider; a number field given values out of range, NaN and infinities; a random series
over the gallery's slider, numbers and level.
