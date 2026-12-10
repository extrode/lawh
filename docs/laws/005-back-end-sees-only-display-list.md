---
id: L005
title: Back ends see only the display-list contract
status: enacted
enacted: 2026-12-10
kind: invariant
scope: src/kit/ui/raster/
proof: scripts/check-raster-imports.sh
check: bash scripts/check-raster-imports.sh
---

## Statement
No module under `src/kit/ui/raster/` imports anything outside this whitelist: `kit.ui.render.contract`, `kit.core` and the standard library, and no import path from `kit.ui.raster`, direct or through the modules it imports, reaches `kit.ui.node`.

## Counterexample looks like
`src/kit/ui/raster/raster.byn` gaining `import kit.ui.node` to read a node's rect directly instead of the chunk's.

## Proof notes
Added `import kit.ui.node` to raster.byn; failed with `raster imports outside the whitelist: src/kit/ui/raster/raster.byn:2:import kit.ui.node`.

2026-12-10 (refactor/render-contract-module): the contract types moved to `kit.ui.render.contract` and the proof now walks the import graph. Re-adding `import kit.ui.render` to raster.byn failed with `kit.ui.raster -> kit.ui.render -> kit.ui.node`; adding `import kit.ui.node` to `contract/glyph-source.byn` (raster's own imports unchanged) failed with `raster reaches the node table: kit.ui.raster -> kit.ui.render.contract -> kit.ui.node`.

2026-12-10: Statement rewritten by owner decision to match the import-graph proof (was: whitelist `kit.ui.render`, `kit.core`, std). The proof also walks `kit.core` now and runs on bash 3.2; with a fixture `kit.ui.raster -> kit.core.probe -> kit.ui.node` it failed with `raster reaches the node table: kit.ui.raster -> kit.core.probe -> kit.ui.node`.
