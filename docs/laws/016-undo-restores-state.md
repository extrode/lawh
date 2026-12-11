---
id: L016
title: Edits followed by as many undos restore the text and selection
status: enacted
enacted: 2026-12-11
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
