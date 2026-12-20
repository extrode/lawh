---
id: L042
title: Cancelling an edit changes nothing
status: proposed
kind: invariant
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every cell edit and every typing inside it, Esc leaves the data, the selection and the scroll offset as they were
before the edit began, and focus on the edited cell (spec 017 R21, R22).

## Counterexample looks like
Esc after typing writes the typed text to the cell, moves the selection, or leaves focus in the hidden field.
