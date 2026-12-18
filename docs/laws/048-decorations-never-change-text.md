---
id: L048
title: Decorations never change the text
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn
---

## Statement
With any decorations (ghost text, inlays, folds, styles, marks), AXValue, copy, the caret offsets after any moves,
and the source equal those of the same view with no decorations (spec 018 R22–R24, R27).

## Counterexample looks like
Copying a line that shows an inlay hint puts the hint's text on the clipboard, or an arrow key stops inside ghost
text, or AXValue includes a fold placeholder.
