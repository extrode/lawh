# Brief (ccc): border ring update without a per-frame slot-sized list

**Branch:** `perf/pipeline-reborder`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them). Also not `src/kit/ui/render/`, `src/kit/ui/node/`.

## Goal
`work/todo.md` "LOW perf (review 2026-12-10, fix/border-ring-rounding): `Pipeline.reborder` allocates a `List<bool>` of
`table.slotCount` on every frame where layout changed anything … not verified: a node going from `display: none` to
shown is in `pass.changed`, else its ring stays 0." In `src/kit/ui/style/pipeline.byn`.
1. Keep the seen list as a `Pipeline` field reused across frames (an epoch per slot, as `resolver.byn` `Positions`
   does), so a frame allocates only when the table grew.
2. Verify the `display: none` → shown case with a test; fix it if the ring stays 0.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/plans/2026-12-10-002-style-frame-wiring.md`,
   `src/kit/ui/style/pipeline.byn`, `src/kit/ui/style/resolver.byn` (`Positions`), `tests/style-pipeline.test.byn`.
2. Tests: a bordered node hidden then shown draws its ring at the snapped width; two consecutive frames that each move one
   node keep correct rings (no stale epoch). `"$bayan" test` passes in full. Break-check each, `git checkout --`.
3. Remove the todo line; one line under `## [Unreleased]` → Changed (and Fixed if (2) needed a fix) in `CHANGELOG.md`.
   Commit, push.

## Report (last message)
The change, test count and result, each break-check, whether (2) was a real bug.
