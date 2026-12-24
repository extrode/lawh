---
id: L045
title: Selections stay valid
status: enacted
enacted: 2026-12-19
proof: tests/control-textview-select.test.byn
check: bash scripts/check-law.sh L045
kind: invariant
scope: src/kit/ui/control/textview*.byn
---

## Statement
After every input event, `textChanged` and `setSelections`, every selection end lies in [0, length] on a grapheme
boundary, the selections are sorted, none overlap, no bare caret touches another selection, and a primary selection exists
(spec 018 R8, R9; L038's sibling). Two selections that only touch stay two (owner, 2026-12-23).

## Counterexample looks like
After a delete that shortens the text, a caret sits past `length` or inside a cluster, two carets on the same
offset stay separate, or the primary index points past the list.
