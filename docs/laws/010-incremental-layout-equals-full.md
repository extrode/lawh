---
id: L010
title: Incremental layout equals a full layout
status: enacted
kind: invariant
scope: src/kit/ui/layout/layout.byn
enacted: 2026-12-10
proof: tests/layout-incremental.test.byn
check: bash scripts/check-law.sh L010
---

## Statement
After any sequence of style, text, tree (append, remove, relocate) and window-size edits, each followed by
`Layout.run`, `Layout.dump` equals the dump of a fresh `Layout` given the same styles and texts and run once on the
same tree and window.

## Counterexample looks like
Growing a flex item's `flexGrow` from 1 to 3, running again, and its next sibling's dumped border box keeping the
old x while a fresh layout moves it.

## Proof notes
Mutation: `compute` skipped a node with its last key even when dirty (`!dirty[s]` dropped); the proof failed at `seed 1, edit 1`. `sameKids` always true is not reached by the random edits; `layout-positioned.test.byn` R11a tests catch it.
