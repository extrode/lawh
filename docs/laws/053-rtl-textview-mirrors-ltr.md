---
id: L053
title: An RTL view mirrors the LTR view
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn, src/kit/ui/control/popover.byn
---

## Statement
With `dir=rtl` the gutter, the scroll bars and the popover placement are the mirror of the same view with
`dir=ltr`; each line's content keeps its own bidi order (spec 018 R26, R33; extends L007).

## Counterexample looks like
In an RTL view the line numbers stay on the left, or a completion popup opens toward the left window edge where
the LTR view opens toward the right.
