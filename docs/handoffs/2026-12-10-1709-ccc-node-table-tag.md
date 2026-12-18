# Brief (ccc): a NodeId from another table is an error

**Branch:** `fix/node-table-tag`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each step.** Time box: 60 minutes.

Do not edit `work/tasklist.md`, `work/status/`, `AGENTS.md`, `.github/` (other sessions own them). Also not `src/kit/ui/render/`, `src/kit/ui/raster/`, `src/kit/ui/style/pipeline.byn`.

## Goal
`work/todo.md` "LOW (review 2026-12-09): a `NodeId` from another window's table resolves silently (`node.byn`; every
table starts root `{0,1}`); add a per-table tag before the accessibility bridge holds ids across windows." Each
`Table` gets a distinct tag carried in every `NodeId` it hands out; any `Table` call given another table's id fails
with the existing stale-id error (or a new `NodeError` case if the spec reads better that way; say which).

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/specs/001-*/001-spec.md` (NodeId, R-numbers on
   stale ids), `src/kit/ui/node/node.byn`, `tests/node.test.byn`, laws whose `scope` is in `src/kit/ui/node/`.
2. Bayān 0.4.4 has no module-level mutable counter (`@threadLocal var` is BYN1069, see `work/todo.md`): if a process-wide
   counter is impossible, take the tag as a `Table.make` argument with a default, or derive it some other deterministic
   way, and say what you chose. Keep `NodeId` small (state its size before/after). Check every `NodeId { … }` literal
   and equality use in `src/` and `tests/` still means the same.
3. Tests: two tables, an id from one given to each public `Table` call on the other fails; ids within one table behave
   as before. `"$bayan" test` passes in full; node-table laws hold (`bash scripts/check-law.sh L0NN`). Break-check,
   `git checkout --`.
4. Remove the todo line; one line under `## [Unreleased]` → Fixed in `CHANGELOG.md`. Commit, push.

## Report (last message)
The design and NodeId size, test count and result, the break-check, anything left open.
