# Brief (ccc): render held chunks missing from the paint order

**Branch:** `fix/render-unordered-chunk`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them).

## Goal
`work/todo.md` "LOW (review 2026-12-10, feat/004-layout): `Renderer.render(through: order)` drops a held chunk whose
node is not in `order` (a node painted but not laid out since its insert). Draw the rest after, or assert." In
`src/kit/ui/render/recorder.byn` (`render`, ~line 104). Draw such chunks after the ordered ones, in tree order, so
nothing painted is silently lost; their damage must be counted as for any other chunk.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/003-renderer/003-spec.md` (paint
   order, damage), `src/kit/ui/render/recorder.byn`, `tests/render*.test.byn`.
2. Test in the renderer test file: three painted nodes, an `order` naming two; the third's pixels appear (or its
   chunk is drawn: use whatever the existing tests observe) after the other two; an `order` naming all three is
   unchanged. Keep the no-order path unchanged. Laws L001–L005 (`docs/laws/`) must still hold:
   `bash scripts/check-law.sh L00N` for each.
3. `"$bayan" test` passes in full. Break-check: remove the fix, see the test fail, `git checkout --`.
4. Remove the todo line; one line under `## [Unreleased]` → Fixed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The change, test count and result, the break-check, anything left open.
