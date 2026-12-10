# Brief (ccc): nested breakpoints are not overlapping custom-property guards

**Branch:** `fix/emit-nested-breakpoints`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them). Also not `src/kit/css/values.byn`.

## Goal
`work/todo.md` "LOW (005 review 2): two custom-property guards on nested breakpoints that are not word subsets
(`min-width:600px` vs `min-width:900px`) are still rejected as overlapping in emit.byn's C1 check; treat implied
ranges as nested." In `src/kit/css/emit.byn` (`overlapping`, ~line 184, used ~line 285): `min-width: 900px`
implies `min-width: 600px`, so a guard on the first nests inside the second, as `max-width` does the other way.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/005-style-compiler/005-spec.md`
   (C1, custom properties under conditions), `src/kit/css/emit.byn`, `tests/css-emit.test.byn`.
2. Treat one condition list as nested in another when each of the outer's conditions is implied by one of the
   inner's: same word, or the same range feature with a tighter bound (`min-*` larger, `max-*` smaller, same
   unit). Anything else stays as today.
3. Tests in `tests/css-emit.test.byn`: `:root` custom property set under `min-width:600px` and again under
   `min-width:900px` compiles with no error; `min-width:600px` vs `max-width:900px` is still reported; mixed units
   still reported. `"$bayan" test` passes in full; `bash scripts/check-style.sh`, `check-style-goldens.sh`,
   `check-style-a8.sh` exit 0; `bash scripts/check-law.sh L012` exits 0. Break-check, `git checkout --`.
4. Remove the todo line; one line under `## [Unreleased]` → Fixed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The rule, test count and result, the break-check, anything left open.
