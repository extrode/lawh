---
id: L050
title: A still view asks nothing
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn
---

## Statement
A frame with no input, no source or decoration change and no resize calls `read`, `styles` and `marks` zero
times and shapes nothing; a caret blink damages only the caret rects (spec 018 R2, R25, R43; L040's sibling).

## Counterexample looks like
An idle frame re-reads the visible lines to compare them, or a blink tick damages the whole text band.
