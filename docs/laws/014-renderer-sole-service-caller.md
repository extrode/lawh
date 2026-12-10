---
id: L014
title: Only the renderer services the node table
status: enacted
enacted: 2026-12-10
proof: scripts/check-service-callers.sh
check: bash scripts/check-service-callers.sh
kind: guard
scope: src/kit/ui/render/recorder.byn
---

## Statement
Outside unit tests, no code in `src/`, `demo/` or `tools/` calls `Table.service()` except `Renderer.render` in
`src/kit/ui/render/recorder.byn` (decision 2026-12-10-002).

## Counterexample looks like
`Pipeline.frame` calling `table.service()` before `renderer.render`, so the renderer gets no removed ids and a
removed node's old bounds are never damaged.

## Proof notes
- Mutation 1: `let _ = table.service()` in `Pipeline.layoutPass` (src/kit/ui/style/pipeline.byn:64) fails with "Table.service() has a caller besides src/kit/ui/render/recorder.byn" naming that line.
- Mutation 2: a second call in `Renderer.setRuns` fails with "recorder.byn calls service() 2 times; only Renderer.render may, once".
