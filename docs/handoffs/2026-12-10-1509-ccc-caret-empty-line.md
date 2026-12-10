# Brief (ccc): caret offset on an empty line

**Branch:** `fix/caret-empty-line`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `src/kit/ui/style/`, `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them).

## Goal
`work/todo.md` line "LOW (review 2026-12-10): `CaretStops.offset(0)` on an empty line returns 0": `CaretStops.offset`
(`src/kit/ui/text/caret.byn`, around line 31) returns 0 when the line has no clusters, so an empty line that starts
at byte x > 0 (the line after a newline) puts the caret at the paragraph start. Store the line's start byte in
`CaretStops` and return it for slot 0 of an empty line.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md` (toolchain, rules), `AGENTS.md`, `docs/specs/002-*/002-spec.md`
   (caret requirements), `src/kit/ui/text/caret.byn`, `tests/caret.test.byn`.
2. Find every place that builds a `CaretStops` (search `CaretStops {` in `src/`, `demo/`, `tests/`) and give it the
   line start. Update the doc comment of `offset`.
3. Test in `tests/caret.test.byn`, named with the caret R#: a paragraph "ab\n\ncd" (or similar) whose empty line
   starts at byte x > 0; `offset(0)` on it is x. Keep the existing empty-paragraph case (start 0) passing.
4. `"$bayan" test` must pass in full. Break-check: return 0 again (change the file's length), see the new test fail,
   `git checkout --`.
5. Remove the todo line from `work/todo.md`; add one line under `## [Unreleased]` → Fixed in `CHANGELOG.md`.
   Commit (`fix:` source, `test:` tests, `docs:` todo/changelog), push.

## Report (last message)
The change by file, test count and result, the break-check result, decisions taken, anything left open.
