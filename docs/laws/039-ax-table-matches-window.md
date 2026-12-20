---
id: L039
title: The AX table matches the window
status: enacted
enacted: 2026-12-21
kind: invariant
scope: src/kit/ui/control/grid*.byn
proof: tests/control-grid-access.test.byn
check: bash scripts/check-law.sh L039
---

## Statement
For every grid state, the published AX table's AXRowCount equals `rowCount`, its AX rows are the window's rows in
order, each AXCell's value equals `text(row, col)`, and an element's key stays the same while its row stays in view
(spec 017 R31–R33).

## Counterexample looks like
After a scroll of one row, VoiceOver reads a stale cell value, the row count is the window's length, or a row still
in view gets a new element.

## Proof notes
60 seeds x 30 steps on a 400 x 300 grid of 0, 1, 9, 30, 1,000 or 1,000,000 rows: one-row and large wheel scrolls,
VoiceOver `focus`/`select` on a held row (overscan ones too), AXScrollToVisible (`ax show`) on any row, ↑/↓ and
`scrollToCell`. After each frame the fake host's published tree is checked: AXRowCount is N; the AXRows are
consecutive and cover the rows the body shows at the grid's offset, holding no more than the 4-row overscan each side
(all on one side at an end); each row's AXCells read `text(row, col)`; and a row in view in two frames keeps its key
and, through an `AxPublisher` with a recording sink, its element. Mutation: a cell of the window's third row reads
the next row's text; L039 failed with "seed 1, first frame: cell (2, 0) reads `r3c0`".
