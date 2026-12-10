# Brief (ccc): column flex base size and shrink factor

**Branch:** `fix/column-flex-base`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `src/kit/ui/style/`, `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them).

## Goal
`work/todo.md` "LOW (review 2026-12-10, feat/004-layout): column flex base size from content is clamped by the
item's min/max block size (row is fixed via `Fit.contentMax`); and the scaled shrink factor uses the border-box base,
CSS the inner base (`flex.byn` shrink loop)." In `src/kit/ui/layout/flex.byn`:
1. In a column container, an item's flex base size from content must not be clamped by its min/max block size (CSS
   Flexbox §9.2 step 3: only the hypothetical main size is clamped). Do as the row direction already does.
2. The scaled flex shrink factor is `flex-shrink × inner flex base size` (§9.7 step 4c), not the border-box base.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/004-layout/004-spec.md` and
   `004-plan.md` (flex requirements), `src/kit/ui/layout/flex.byn`, `tests/layout-flex.test.byn`.
2. Fix each with a test in `tests/layout-flex.test.byn`, named with the 004 R#, whose expected sizes you derive by
   hand from the CSS algorithm (write the arithmetic in the test's fixture comment): (1) a column item whose content
   is taller than its `max-block-size` next to a growing sibling; (2) two shrinking items with equal border-box bases
   but different padding.
3. `"$bayan" test` passes in full; existing layout goldens unchanged unless the fix changes them, in which case
   say which and why. Break-check each fix, `git checkout --` after.
4. Remove the todo line; one line under `## [Unreleased]` → Fixed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The change by file, test count and result, each break-check, decisions taken (cite the CSS section), anything left open.
