---
id: L049
title: Hit test inverts caret geometry
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn
---

## Statement
For every caret stop on a laid-out row (bidi, wrap, chunks, tabs, stand-ins, inline boxes), hit-testing the middle
of its caret rect returns that stop, with its affinity (spec 018 R6, R10, R13; over spec 008's torture corpus).

## Counterexample looks like
Clicking the middle of the caret drawn after an Arabic run in an LTR line returns the stop on the run's other
edge, or a click inside a tab lands on an offset no caret stop has.
