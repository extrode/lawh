---
id: L016
title: Edits followed by as many undos restore the text and selection
status: enacted
enacted: 2026-12-11
proof: tests/laws-edit.test.byn
check: bash scripts/check-law.sh L016
kind: invariant
scope: src/kit/ui/edit/
---

## Statement
For every initial text and selection, and every sequence of n editing commands (typing, deletions, cut, paste,
transpose, yank, newline) that each change the text, applying n undos returns the text and the selection to the
initial state.

## Counterexample looks like
Select `"bc"` in `"abcd"`, type `"x"`, undo: the text is `"abcd"` again but the caret sits at 1 with nothing selected,
instead of the selection 1..3.

## Proof notes
- Mutation: `restore` sets `anchor = e.caret` instead of `e.anchor` (src/kit/ui/edit/field.byn). Fails with seed 286, windows, "xfooab" caret 4 anchor 5: after the undos the anchor is 4.
