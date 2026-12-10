# Brief (ccc): idle service()/render allocate nothing

**Branch:** `perf/idle-render-early-return`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
`work/todo.md` line "Spec 003: an idle `service()`/`render` allocates empty lists (paint ids, removed ids, pending, order)". Return early on an idle frame (no paint ids, no removed ids, no pending damage) before building any list, in `src/kit/ui/node/node.byn` `Table.service()` and `src/kit/ui/render/recorder.byn` `Renderer.render`. Read the for-ai lesson on empty list literals first: if an empty literal costs no heap call, say which lists actually allocate and fix only those.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `docs/specs/003-*/003-spec.md` (R8), both files, `tests/render*.test.byn`.
2. Early return with output identical to today (same frame result, zero chunks, zero pixels). If the codebase has an allocation counter or test hook use it; otherwise assert the idle path's observable result and say the allocation itself is unmeasured.
3. `bash scripts/install-bayan.sh`, then the installed `bayan test` (see README). Break-check (length-changing revert, test fails, `git checkout --`).
4. Remove the todo line, add a `CHANGELOG.md` line under `## [Unreleased]`. Commit, push the branch.

## Report (last message)
The change, test counts, break-check result, what remains unmeasured.
