# Brief (ccc): renderer per-frame O(nodes) work

**Branch:** `perf/render-order-cache`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them). Also not `src/kit/ui/style/`, `src/kit/ui/layout/`, `src/kit/ui/node/`.

## Goal
Three `work/todo.md` lines (spec 003): `Renderer.render` rebuilds `frame.order` from `table.nodes()` on every
non-idle frame; `Software.draw` tests every chunk in `frame.order` per damage rect, O(damage × nodes); an idle
`service()`/`render` allocates empty lists. Measure first; fix what the numbers show matters.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/003-renderer/003-spec.md` (R5–R8, R18),
   `src/kit/ui/render/recorder.byn`, `src/kit/ui/raster/raster.byn`, `tests/render*.test.byn`, `tests/raster.test.byn`,
   laws `docs/laws/001`–`005`.
2. Measure: a 10,000-node table, one leaf repainted per frame; time 100 frames of `render` + `Software.draw` before and
   after (report numbers, do not assert timings). Cache the tree order and update it on insert/remove/reorder (the
   table's shape counter or service output tells you when), and cull chunks per damage rect with something cheaper
   than a full scan (sorted bounds or a coarse grid), only where the measurement shows a gain. Idle frames: return early
   with no allocation if `service` allows it without an API change.
3. Tests: order after insert, remove, reorder and relocate equals `table.nodes()` pre-order (seeded random edits, 200
   steps); damage culling draws exactly the chunks a full scan draws (seeded). `"$bayan" test` passes in full;
   `bash scripts/check-law.sh L00N` for L001–L005 exit 0; render goldens unchanged. Break-check each, `git checkout --`.
4. Remove the todo lines you closed; one line under `## [Unreleased]` → Changed in `CHANGELOG.md`. Commit, push.

## Report (last message)
Timings before/after, the design, test count and result, each break-check, lines left open and why.
