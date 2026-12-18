# Brief (ccc): drawn border ring matches layout's snapped inset

**Branch:** `fix/border-ring-rounding`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them). Also not `src/kit/ui/style/resolver.byn`.

## Goal
`work/todo.md` "LOW (pipeline review): `decorationOf` rounds border width alone while layout snaps box edges, so at
fractional scales the drawn ring can be 1px off the content inset (src/kit/ui/style/pipeline.byn)." Make the drawn
border width the difference between the snapped border box and the snapped padding box edge layout produced, so the
ring and the content inset agree at every scale factor.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/plans/2026-12-10-002-style-frame-wiring.md`,
   `src/kit/ui/style/pipeline.byn` (`decorationOf`), `src/kit/ui/layout/layout.byn` (snapping, `borderBox`,
   `contentBox`, `factor`), the pipeline tests (`tests/*pipeline*.test.byn`).
2. Test at scale factors 1.0, 1.25, 1.5 and 1.75 with a border of 1 and of 3 at a fractional box origin: the drawn ring's
   inner edge equals layout's padding-box edge in device pixels. `"$bayan" test` passes in full. Break-check,
   `git checkout --`.
3. Remove the todo line; one line under `## [Unreleased]` → Fixed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The change, test count and result, the break-check, anything left open.
