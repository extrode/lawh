# Brief (ccc): test a grapheme cluster that crosses a bidi run boundary

**Branch:** `test/caret-cluster-run-boundary`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
`work/todo.md` line "LOW (review 2026-12-10): no test for a grapheme cluster that crosses a run boundary". `src/kit/ui/text/caret.byn` decides a cluster belongs to the run holding its first byte. NSMs take the preceding type (rule W1), so a natural string never splits a cluster; the test needs a hand-built `BidiLine`.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `src/kit/ui/text/caret.byn`, `src/kit/ui/text/bidi.byn` (`BidiLine`, its runs), the caret tests under `tests/`.
2. Build a `BidiLine` whose run boundary falls inside a cluster (e.g. base letter in an LTR run, combining mark in an RTL run) and assert caret positions/movement treat the cluster as one unit in the first byte's run. If the code does not do that, fix it and say so. Never guess APIs; toolchain pinned to Bayān 0.4.4.
3. `bash scripts/install-bayan.sh`, then the installed `bayan test` (see README). Break-check (length-changing break of the first-byte rule, test fails, `git checkout --`).
4. Remove the todo line; `CHANGELOG.md` only if code changed. Commit, push the branch.

## Report (last message)
Tests added with counts, break-check result, any bug found.
