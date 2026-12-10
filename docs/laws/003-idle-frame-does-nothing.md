---
id: L003
title: An idle frame records nothing and writes nothing
status: enacted
enacted: 2026-12-10
kind: property
scope: src/kit/ui/render/recorder.byn
proof: tests/laws.test.byn
check: bash scripts/check-law.sh L003
---

## Statement
For every scene, a `render` call made when no node has pending paint, no node was removed since the last frame, and the window size
is unchanged, returns a
frame with zero recorded chunks and empty damage, and drawing it writes zero pixels.

## Counterexample looks like
Calling `render` twice in a row on an unchanged 64×48 scene, and the second frame reporting `recorded == 1` or
the back end's `pixelsWritten` growing.

## Proof notes
Made `Renderer.render` damage the whole window every frame; the idle-frame assertion at tests/laws.test.byn:100 failed.
