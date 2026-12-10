# Brief (ccc): close node and bidi test gaps

**Branch:** `test/node-bidi-gaps`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Three `work/todo.md` lines, tests only unless a test exposes a bug:
- "kit.ui.node `dump` carries its depth (O(n)), but no test fails if it goes back to `depthAt` per node".
- "LOW (review 2026-12-09): the slot-retire branch (`node.byn:544-547`, generation at `u32` max) has no test".
- "LOW (review 2026-12-09): `BidiParagraph.line` panics when `from > until` (`src/kit/ui/text/bidi.byn:144`), with no test" — here decide: if a panic on caller error is the module's convention, test that it is reported; otherwise make it an error return in the file's existing style. Say which in the report.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `src/kit/ui/node/node.byn`, `src/kit/ui/text/bidi.byn`, `tests/node.test.byn`, the bidi tests. Read each todo line in full.
2. Write the tests (a counter or walk-count hook already in the code, if one exists, for the `dump` cost; do not add public API just for a test without saying so). Run `bash scripts/install-bayan.sh`, then the installed `bayan test` (see README). Break-check each test (length-changing break, fails, `git checkout --`).
3. Remove the closed todo lines; `CHANGELOG.md` only if code changed. Commit, push the branch.

## Report (last message)
Tests added with counts, break-check results, any bug found, anything left open.
