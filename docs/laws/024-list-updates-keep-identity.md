---
id: L024
title: List updates keep every remaining item's identity, focus and caret
status: proposed
kind: invariant
scope: src/kit/ui/control/list.byn
---

## Statement
For every virtualized list and every sequence of inserts, removes and scrolls, every item that remains and is
visible before and after a step keeps the same row node; the item that held focus before a step still holds it
after, unless that item was removed; and a field in that item keeps its text, caret and selection (spec 011 LC2;
R5). IME composition state joins this statement once IME is forwarded to Lawh.

## Counterexample looks like
Item 7 holds focus with its field's caret at 3. One row is inserted at index 2. Afterwards item 7 is bound to a
different node, focus is on item 6, or the caret is at 0.
