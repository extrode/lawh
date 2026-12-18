# Brief (ccc): diagnose lengths too large to emit

**Branch:** `fix/emit-huge-lengths`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them).

## Goal
`work/todo.md` "LOW (005 review): huge lengths (`1e300px`) saturate to ~9.2e12pt in `emitFloat` with no diagnostic
(src/kit/css/emit.byn); deterministic, but silent." Law L012 (`docs/laws/012-*.md`) says no declaration is dropped
or changed silently. A number whose emitted value would not equal the parsed one gets an error on the declaration
(line and column inside it), naming the largest supported magnitude.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `src/kit/css/emit.byn` (`emitFloat`, its callers
   ~line 545 and 689), `src/kit/css/values.byn` (where a length is parsed: the best place for the check may be there),
   `tests/css-emit.test.byn`, `tests/css-values.test.byn`.
2. Tests: `inline-size: 1e300px` is an error at the declaration; the largest supported value compiles unchanged;
   a negative huge value is an error too. `"$bayan" test` passes in full; `bash scripts/check-style.sh`,
   `check-style-goldens.sh`, `check-style-a8.sh`, `bash scripts/check-law.sh L012` exit 0. Break-check, `git checkout --`.
3. Remove the todo line; one line under `## [Unreleased]` → Fixed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The bound chosen and why, test count and result, the break-check, anything left open.
