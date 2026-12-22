---
id: L019
title: The accessibility tree equals the node tree
status: enacted
enacted: 2026-12-11
kind: invariant
scope: src/kit/ui/node/
proof: tests/laws-ax.test.byn
check: bash scripts/check-law.sh L019
---

## Statement
For every node table, after any sequence of inserts, removals, renames, state-flag changes, text edits and layouts,
the published `AxTree` holds exactly one element per node with a layout box, plus the grid's virtual row, cell and
column elements, which are not nodes and which L039 covers (decision 016). Each element's role (by the role
table), name, value, test id, enabled and focused states, selection, and frame (window points converted to screen
points) equal the node's, and parents and order follow the node tree.

## Counterexample looks like
A text field's value is edited from "ab" to "abc" and laid out again, but its element still reports "ab". Or a
removed node's element is still a child of the window.

## Proof notes
Amended 2026-12-21 (decision 016): grid AX elements (spec 017 T23b) are extra elements outside this law; the oracle
compares node elements only, and L039 proves the grid's.
Seeded random operations (300 seeds x 40 steps), compared after each step with a pre-order oracle walk of the table.
Mutation: `parents.append(me + 1)` in `Table.axTree`; L019 failed with "seed 288, step 4 (append): element 1: parent 1
want 0". The proof covers the kit-level tree in window points; the screen-point conversion is checked with the macOS
publisher (007 T3). The root keeps its box under `display: none` (it is the window), so the proof never hides it.
011 T6: value, selection and tick are capabilities; the proof gives a text value to any node and the toggle to random
nodes, and its oracle reads none of them from the role. Mutation: tick `off` for slot 1 when ticked; L019 failed with
"seed 5, step 34 (toggle): element 1: tick off want on".
The proof also gives random nodes expand, choice, range, place and labelled-by, and flips the expanded and selected flags
on any node; the oracle compares all of them. Mutation: `expanded` always false in `Table.axTree`; L019 failed with
"seed 2, step 3 (capability): element 0: expanded false want true".
