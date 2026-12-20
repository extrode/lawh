---
id: L039
title: The AX table matches the window
status: proposed
kind: invariant
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every grid state, the published AX table's AXRowCount equals `rowCount`, its AX rows are the window's rows in
order, each AXCell's value equals `text(row, col)`, and an element's key stays the same while its row stays in view
(spec 017 R31–R33).

## Counterexample looks like
After a scroll of one row, VoiceOver reads a stale cell value, the row count is the window's length, or a row still
in view gets a new element.
