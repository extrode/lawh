# Brief (ccc): tighten two test harnesses

**Branch:** `test/harness-gaps`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Two `work/todo.md` lines:
- "LOW (review 2026-12-10, ebf9491..ec5cbfc): `tests/laws-style.test.byn:51-53` falls back to `t.root` when `append` fails" — make the harness fail the test on an `append` failure instead of silently editing the root.
- "LOW (review 2026-12-10, test/node-bidi-gaps): the O(n) `dump` test ... counts only moves through the passed `moves` reference" — count the walk so that a per-node depth lookup through public `depth(idAt(s))` or any other uncounted loop fails the test (e.g. a table-level step counter the table already has, `steps`, if it covers `depthAt`; add counting inside `depthAt` itself rather than at the call site). No new public API without saying so in the report.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `tests/laws-style.test.byn`, `src/kit/ui/node/node.byn` (`dump`, `depth`, `depthAt`, `steps`), `src/kit/ui/node/node.test.byn`.
2. `bash scripts/install-bayan.sh`, then the installed `bayan test` (see README). Break-check the dump test: make `dump` call public `depth(idAt(s))` per node (length-changing), see it fail, `git checkout --`.
3. Remove the two todo lines. Commit, push the branch.

## Report (last message)
Changes, test counts, break-check result.
