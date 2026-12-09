# Brief (ccc): node table review LOWs (dump depth, end insert, idle service, stale descendant marks)

**Branch:** `fix/node-table-lows`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Four LOWs from the 2026-12-09 node-table review (`work/todo.md`, Now-ish), all in `src/kit/ui/node/node.byn`.
Line numbers are from the review; find the code by name if they moved.

1. `dump` (~l.374) calls `depthAt` per node: O(n·depth). Carry the depth in the pre-order walk. Test: a
   10,000-deep chain dumps (the golden output must not change for existing dump goldens).
2. `insert(…, at: childCount)` (~l.235-239, `childAt` ~413-423) walks the sibling list though `lastChildren[p]` is
   known. Short-cut the end position so N appends cost O(N). Test: inserting at `childCount` gives the same tree and
   dump as before; an instrumented or counted step check if the module already counts steps, else a test of order.
3. `service` (~l.344-345) builds a `List<i32>` on an idle frame. Return early when nothing is marked
   (`marks[0] == 0` or the module's equivalent). Constitution: zero work when idle. Test: an idle `service` after a
   serviced frame returns zero counts (and allocates nothing, if the module counts allocations or steps).
4. `remove`, `relocate`, `clearRegion` (~l.246-249, 263-271, 330-335) leave `descendant` marks on the old ancestor
   chain with nothing pending below; the next walk visits that stale path, so the spec 001 R6 bound holds only right
   after a serviced walk. Clear stale marks on the way up (stop at the first ancestor that still has a marked child
   or own pending bit). Test: mark a deep leaf, remove it before servicing; the next `service` visits only the root
   (or whatever the R6 count is with nothing pending).

Leave the other node LOWs (R6 acceptance wording, slot-retire test, cross-table tag, `BidiParagraph.line` panic)
alone: they need an owner decision or a Bayān feature.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/lessons/for-ai.md`,
   `docs/specs/001-node-table/001-spec.md` (R5–R7), and `docs/constitution.md`.
2. All tests pass before and after (`"$bayan" test`; 90 before). Each fix gets a test that fails when that fix is
   reverted: break-check each one (revert the fix, changing the file's length; see the test fail; restore).
3. `scripts/check-unicode-tables.sh` still passes (node goldens are generated; regenerate with the documented
   generator only if a dump golden changes, and say why).
4. Remove the four lines from `work/todo.md`. Source and tests in separate commits, conventional prefixes. Push.

## Report (last message)
Per the common file, plus: test counts before/after, each break-check result, any LOW you could not fix and why.
