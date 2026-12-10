# Brief (ccc): measure, then if it shows, stop rebuilding layout.paintOrder per frame

**Branch:** `perf/paint-order-reuse`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
`work/todo.md` line "LOW perf (review 2026-12-10, perf/render-order-cache): `Pipeline.frame` always passes `through: layout.paintOrder`", so the renderer's cached pre-order never runs in production and `drawn` is rebuilt O(order) per damaged frame. First measure: 10,000 nodes, 100 frames each changing one leaf's colour, through `Pipeline.frame` (the existing benches in `tests/` or `bench/` show the style; reuse it). If `paintOrder` + `drawn` are under 10% of frame time, write the numbers into the todo line and stop with no code change. Otherwise cache `layout.paintOrder` keyed on what invalidates it (layout's own order stamp, if it has one: `orderStale` in `src/kit/ui/layout/layout.byn`) and let the renderer reuse its `drawn` when the order list is the same.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `src/kit/ui/style/pipeline.byn`, `src/kit/ui/layout/layout.byn` (`paintOrder`, `orderStale`), `src/kit/ui/render/recorder.byn` (`render`, `drawn`, `refreshTree`).
2. `bash scripts/install-bayan.sh`, then the installed `bayan test` (see README). Any code change needs a test that an order change (insert, z-index change) still repaints correctly, and a break-check (length-changing, fails, `git checkout --`).
3. Update the todo line (numbers, or remove it if fixed), `CHANGELOG.md` if code changed. Commit, push the branch.

## Report (last message)
Measured numbers before/after, the change or why none, test counts, break-check result.
