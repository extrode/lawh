# Brief (ccc): table tag follow-ups in the render cache and Layout

**Branch:** `fix/table-tag-followups`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Two `work/todo.md` lines from the batch 4 review (2026-12-10):
- "the render-order cache key is `table.shape` + `table.nodeCount`" — `src/kit/ui/render/recorder.byn` `refreshTree`: add `table.tag` to the key so a Renderer handed a second table with equal counters rebuilds.
- "`Layout.tag` is one field overwritten by every `ensure`" — `src/kit/ui/layout/layout.byn`: a Layout that sees ids from a second table must not stamp stale tags silently. Pick the simplest fix: either the Layout binds to one table tag on first `ensure` and fails loudly (existing error style in that file) on another, or it resets its slot state when the tag changes. Say which and why in the report.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `src/kit/ui/node/node.byn` (`Table.tag`, `NodeId`), the two files above and their tests (`tests/render*.test.byn`, `tests/layout*.test.byn`).
2. Fix both. Never guess Bayān APIs; the pinned toolchain is 0.4.4.
3. Tests for each: two tables with equal shape/count through one Renderer; one Layout handed ids of two tables. Run `bash scripts/install-bayan.sh`, then the installed `bayan test` (see README). Break-check each fix (length-changing revert, test fails, `git checkout --`).
4. Remove the two todo lines, add `CHANGELOG.md` Fixed lines under `## [Unreleased]`. Commit, push the branch.

## Report (last message)
The change, test counts, break-check results, anything left open.
