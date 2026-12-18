# Brief (ccc): no class list allocation for nodes without classes

**Branch:** `perf/node-class-alloc`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them).

## Goal
`work/todo.md` "LOW perf (005 review): `Table.create` allocates one class list per node even with no classes
(src/kit/ui/node/node.byn); unmeasured." Make a node with no classes cost no list allocation (for example an empty
shared state, or allocate on first `addClass`/`setClasses`), keeping every `Table` API's behaviour.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/001-*/001-spec.md`,
   `src/kit/ui/node/node.byn` (`classLists`, `create`, `addClass`, `removeClass`, `hasClass`, `classCount`,
   `classAt`, slot reuse on remove), `tests/node.test.byn`.
2. Measure first: create 100,000 nodes, report time before/after (in the report, not as an assertion). Tests: a reused
   slot after remove carries no old classes; classCount/classAt/hasClass on a never-classed node; add then remove
   leaves the node equal to a never-classed one. Laws L006–L010 (`docs/laws/`) that cover the node table must hold:
   `bash scripts/check-law.sh L0NN` for each with `scope` in `src/kit/ui/node/`. `"$bayan" test` passes in full.
   Break-check, `git checkout --`.
3. Remove the todo line; one line under `## [Unreleased]` → Changed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The design, the timing, test count and result, the break-check, anything left open.
