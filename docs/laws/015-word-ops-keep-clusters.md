---
id: L015
title: Word moves, selections and deletions never split a grapheme cluster
status: enacted
enacted: 2026-12-11
proof: tests/laws-edit.test.byn
check: bash scripts/check-law.sh L015
kind: property
scope: src/kit/ui/edit/
---

## Statement
For every text and every caret position, under every convention (mac, windows, gtk), each word command a
`TextField` runs (word moves, word selections including double-click, word deletions forward and backward) leaves
both ends of the selection, and both ends of any deleted range, on grapheme cluster boundaries of the text as it
was before the command.

## Counterexample looks like
Text `"ab👩‍💻 cd"` with the caret after `👩`: `deleteWordBackward` removes `"👩"` alone, leaving `"ab‍💻 cd"`,
whose first remaining cluster begins with a lone ZWJ.

## Proof notes
- Mutation: `deleteWordForward` stops one scalar before the word end (src/kit/ui/edit/field.byn). Fails with seed 299, text "سلامab4..4e\u0301 4ab", mac `ctrl-alt-backspace`, caret 13: the deleted range ends inside a cluster.
