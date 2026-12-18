# Brief (ccc): CSS min() of zero percents, and diagnostic de-duplication

**Branch:** `fix/css-min-percent-flush`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `src/kit/ui/style/`, `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them).

## Goal
Two `work/todo.md` lines under "Dropped" that are small and clear:
1. "`min(0%, 10%)` folds to `points 0`, not `percent 0`" (`src/kit/css/values.byn`, the min/max/clamp fold near
   lines 483–530). A fold whose operands are all percent must stay percent, including when the result is 0.
2. "`emit.byn` `flush` de-duplicates diagnostics by a linear scan of an ever-growing list, O(n^2)"
   (`src/kit/css/emit.byn` `flush`, around line 121). Keep the same output (same order, same de-duplication key
   `file:line:column:severity:message:fix`), look up seen keys in a `Map<string, bool>` (Bayān 0.4.4 has `Map` with
   `tryGet(at:)` and `map[k] = v`).

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/005-style-compiler/005-spec.md`,
   the two files above, `tests/css-values.test.byn`, `tests/css-emit.test.byn`, `tests/css-diagnostics.test.byn`.
2. Fix 1 with a test in `tests/css-values.test.byn`: `min(0%, 10%)` is `percent 0`; `max(0%, -5%)` likewise; a
   mixed points/percent case keeps its current behaviour.
3. Fix 2 with a test that a diagnostic reported twice is passed on once, and that order is kept (one may exist;
   extend it rather than duplicate).
4. `"$bayan" test` passes in full, and `bash scripts/check-style.sh`, `bash scripts/check-style-goldens.sh`,
   `bash scripts/check-style-a8.sh` exit 0 (if a generated file changes, regenerate with the script's `--update` and
   say why in the report). Break-check each fix, `git checkout --` after.
5. Move both lines out of `work/todo.md`; one line each under `## [Unreleased]` → Fixed in `CHANGELOG.md`.
   Commit, push.

## Report (last message)
The change by file, test count and result, each break-check, decisions taken, anything left open.
