---
id: L003
title: An idle frame records nothing and writes nothing
status: enacted
enacted: 2026-12-10
kind: property
scope: src/kit/ui/render/recorder.byn
---

## Statement
For every scene, a `render` call made when no node has pending paint, no node was removed since the last frame, and the window size
is unchanged, returns a
frame with zero recorded chunks and empty damage, and drawing it writes zero pixels.

## Counterexample looks like
Calling `render` twice in a row on an unchanged 64×48 scene, and the second frame reporting `recorded == 1` or
the back end's `pixelsWritten` growing.
