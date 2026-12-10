# Brief (ccc): column flex container auto size and automatic minimum

**Branch:** `fix/column-flex-auto`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them). Also not `src/kit/ui/layout/layout.byn` beyond what a fix strictly needs (another session edits it); say so if you must.

## Goal
Two `work/todo.md` lines under "Later", both in `src/kit/ui/layout/flex.byn` (spec 004 R9):
1. "Column flex container of auto block size … its main size sums the items' `target` before §9.7 sets it (0) … Should
   sum the hypothetical main sizes (§9.3)." Fix in `lineOuter` / before `resolveFlexible`.
2. "Column flex automatic minimum … uses the item's content height including its own specified block size; CSS ignores
   the specified size there (row direction does, via `Fit.contentMin`)." Make the column direction match (CSS
   Flexbox §4.5: the content-based minimum size is the min-content size; a specified size suggestion caps it, it does
   not replace the content).

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/004-layout/004-spec.md` (R9),
   `src/kit/ui/layout/flex.byn`, `tests/layout-flex.test.byn` (the `columnWithContent` helper is reusable).
2. One test per fix in `tests/layout-flex.test.byn`, named "R9: …", expected sizes derived by hand from the CSS
   algorithm with the arithmetic in the fixture comment: (1) an auto-height column container holding a 30-tall item
   and a gap is 30 + gap tall, the item 30; (2) a column item with `block-size: 10`, content 40, `overflow` visible,
   in a 20-tall container: its automatic minimum is min(specified 10, content 40) = 10 per §4.5, say what the code
   gives before and after.
3. `"$bayan" test` passes in full; say which existing tests changed, if any, and why. Break-check each fix
   (length-changing edit), `git checkout --` after.
4. Remove the two todo lines; one line each under `## [Unreleased]` → Fixed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The change by file, test count and result, each break-check, decisions taken (cite the CSS section), anything left open.
