---
id: L051
title: A scrolled view equals a fresh view
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn
---

## Statement
After any script of scrolls, edits, resizes and decoration changes, the view's frame equals that of a view built
fresh at the same anchor, selections and decorations (spec 018 R3, R4; L001 for the line cache, L035's sibling).

## Counterexample looks like
After an edit above the viewport the line cache relocates a laid line to the wrong row, so the scrolled view shows
a line a fresh view does not.
