---
id: L011
title: An idle frame does no style work
status: enacted
kind: invariant
scope: src/kit/ui/style/resolver.byn
enacted: 2026-12-10
---

## Statement
After any sequence of class, flag, tree and condition edits, each followed by `Styler.run` and the frame's service
walk, a further `Styler.run` with no edit in between and the same `Conditions` resolves 0 nodes and sets no layout,
paint or style mark on any node.

## Counterexample looks like
Toggling `:hover` on one node, running the styler and servicing the frame, then running the styler again with
nothing changed and its `resolved` counter reading 1.
