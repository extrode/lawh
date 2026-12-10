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
No module under `src/kit/ui/raster/` imports anything outside this whitelist: `kit.ui.render`, `kit.core` and the standard library.

## Counterexample looks like
`src/kit/ui/raster/raster.byn` gaining `import kit.ui.node` to read a node's rect directly instead of the chunk's.

## Proof notes
Added `import kit.ui.node` to raster.byn; failed with `raster imports outside the whitelist: src/kit/ui/raster/raster.byn:2:import kit.ui.node`.
