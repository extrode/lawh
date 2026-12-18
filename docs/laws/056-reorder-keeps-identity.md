---
id: L056
title: A reorder keeps identity
status: proposed
kind: invariant
scope: src/kit/ui/control/grid-order.byn
---

## Statement
After any reorder (sort, reversal, filter, streamed merge, or key change), the selection, anchor, active row, open
editor, and top visible row still name the same model rows as before, minus any rows the filter removed, and an open
editor keeps its text and caret (spec 017 R58; decision 009).

## Counterexample looks like
Sorting while editing "Bob" moves the editor onto another row, drops the typed text, or leaves the selection pointing
at different rows.
