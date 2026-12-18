# Brief (ccc): cache window rects per layout pass

**Branch:** `perf/layout-anchor-cache`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them). Also not `src/kit/ui/layout/flex.byn` (another session edits it).

## Goal
`work/todo.md` "MEDIUM (review 2026-12-10, feat/004-layout): `borderBox`/`edgesOf`/`hasBox` walk the anchor chain
per call, so `place` and a missed `hitTest` are O(n·depth) (11,111 nodes: ~0.75 ms per missed hit). Cache window
rects per pass." In `src/kit/ui/layout/layout.byn` (`borderBox` ~line 727, `edgesOf`, `hasBox`).

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/004-layout/004-spec.md` (R6, R13
   hit testing, incremental requirements), `src/kit/ui/layout/layout.byn`, tests `tests/layout*.test.byn`.
2. Cache each node's window-space origin per slot, valid for one pass: filled lazily on first use (or during
   `run`'s placement), dropped by anything that can move a box (`run`, style change, insert/remove, scroll if any).
   Choose the invalidation that is simplest and provably not stale; an epoch counter per pass (as
   `src/kit/ui/style/resolver.byn` `Positions` does) is one option. Never return a rect from an earlier pass.
3. Expose a walk counter (`public i64 anchorWalks`) and test in a layout test file: (a) after `run`, N calls of
   `borderBox` on nodes of one deep chain walk the chain at most once per node; (b) after an edit that moves an
   ancestor and a new `run`, `borderBox` gives the new position (staleness test); (c) `hitTest` miss results
   unchanged. Break-check: drop the invalidation, see (b) fail; drop the cache, see (a) fail; `git checkout --`.
4. `"$bayan" test` passes in full. Remove the todo line; one line under `## [Unreleased]` → Changed in
   `CHANGELOG.md`. Commit, push.

## Report (last message)
The design (what invalidates), files, test count and result, each break-check, a before/after timing if you measured one.
