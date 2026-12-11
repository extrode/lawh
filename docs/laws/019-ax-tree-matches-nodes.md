---
id: L019
title: The accessibility tree equals the node tree
status: enacted
enacted: 2026-12-11
kind: invariant
scope: src/kit/ui/node/
---

## Statement
For every node table, after any sequence of inserts, removals, renames, state-flag changes, text edits and layouts,
the published `AxTree` holds exactly one element per node with a layout box. Each element's role (by the role
table), name, value, test id, enabled and focused states, selection, and frame (window points converted to screen
points) equal the node's, and parents and order follow the node tree.

## Counterexample looks like
A text field's value is edited from "ab" to "abc" and laid out again, but its element still reports "ab". Or a
removed node's element is still a child of the window.
