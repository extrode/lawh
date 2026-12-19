---
id: L055
title: The kept order is a fresh sort
status: enacted
enacted: 2026-12-19
proof: tests/control-grid-order.test.byn
check: bash scripts/check-law.sh L055
kind: invariant
scope: src/kit/ui/control/grid-order.byn
---

## Statement
After any sequence of appends, key changes, reversals, group or filter changes, and arranges, `GridOrder`'s view
equals a fresh stable sort of the current frozen keys by (group, key in direction, tie key ascending, row id),
filtered (spec 017 R46–R48; decision 009).

## Counterexample looks like
Rows streamed in batches or renamed mid-sort end up out of order, missing, or duplicated compared to sorting the
current keys from scratch.
