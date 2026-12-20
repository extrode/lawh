---
id: L043
title: Declared damage covers the change
status: enacted
enacted: 2026-12-18
proof: tests/render-damage.test.byn
check: bash scripts/check-law.sh L043
kind: property
scope: src/kit/ui/render/
---

## Statement
For every frame in which a node gives damage rects instead of its extent, the frame drawn only inside the frame's
damage equals the same frame drawn whole (spec 017 plan "Damage").

## Counterexample looks like
A hover or selection change across rows leaves a stale fill or glyph outside the declared rects, which a whole
redraw does not have.
