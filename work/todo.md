# Todo — Lawh

The unscheduled backlog: everything known to be worth doing that nobody has committed to a date.
Items enter here from anywhere (a review comment, an out-of-scope note, a bug found in passing)
and leave by being promoted into `status/next.md` or dropped with a reason.

Keep it honest rather than tidy. A backlog that only contains things someone intends to do is a
wish list; the value is in recording the ones nobody has got to yet.

## Now-ish

Small, clear, and could be picked up without a design decision.

- Drop `.fs` from `package.byn` capabilities once Bayān has a test-only capability; today only the node goldens
  (`tests/node.test.byn`) read files (Bayān 0.4.4 gap: capabilities bound tests and library alike).
- Replace kit.ui.node's `u32` state word with `Set<StateFlag>` when Bayān ships `Set<T>` (not in 0.4.4).
- Rename `StateFlag.ticked` to `checked` if Bayān ever makes `checked` contextual; it is a reserved keyword in 0.4.4.
- LOW (review 2026-12-09): `dump` (`src/kit/ui/node/node.byn:374`) calls `depthAt` per node, O(n·depth); carry the
  depth in the pre-order walk (10k-deep chain: ~50M parent steps per dump).
- LOW (review 2026-12-09): `insert(…, at: childCount)` (`node.byn:235-239`, `childAt` 413-423) walks the sibling list
  though `lastChildren[p]` is known; N appends via `insert` cost O(N²). Short-cut the end position.
- LOW (review 2026-12-09): `service` (`node.byn:344-345`) builds a `List<i32>` on an idle frame; return early when
  `marks[0] == 0` (constitution: zero work when idle).
- LOW (review 2026-12-09): remove, relocate and clearRegion (`node.byn:246-249`, 263-271, 330-335) leave `descendant`
  marks on the old ancestor chain with nothing pending below; the next walk visits that stale path, so the R6 bound
  holds only right after a serviced walk. Clear stale marks on the way up, plus a test.
- LOW (review 2026-12-09): `tests/node.test.byn:384-385` asserts `1 + d + siblings`; spec R6 acceptance still says
  `d + siblings`. Settle with the open-question proposal in `001-spec.md`.
- LOW (review 2026-12-09): the slot-retire branch (`node.byn:544-547`, generation at `u32` max) has no test; needs a
  test-only way to set a slot's generation.
- LOW (review 2026-12-09): a `NodeId` from another window's table resolves silently (`node.byn:148-151`; every table
  starts root `{0,1}`); add a per-table tag before the accessibility bridge holds ids across windows.
- LOW (review 2026-12-09): `BidiParagraph.line` panics when `from > until` (`src/kit/ui/text/bidi.byn:144`), with no test:
  Bayān 0.4.4 has no way to assert a panic (Bayān gap). Add one when it does.
- Call `scripts/check-unicode-tables.sh` from CI once the tables are in (spec 002 R7 fresh-run, R8 imports)
- LOW (review 2026-12-09, merge of 002 fixes): `scripts/check-unicode-tables.sh:27-37` never runs
  `tools/unicode/gen-bidi.byn` nor checks `testdata/unicode/18.0.0/SHA256SUMS-bidi`; a hand edit to `bidi-tables.byn`
  or `tests/bidi-conformance-cases.test.byn` passes it.
- LOW (same review): `tools/unicode/gen-bidi.byn:273-274` says the package declares no `fs` capability, but
  `package.byn` still has `.fs` (node goldens), and the comment explaining why `.fs` is there was deleted.

## Later

Real, but needs a decision, a dependency, or more information first. Say which.

- Style resolution (spec 005) must mark children when an inherited value changes; the node table's walk only
  clears marks and does not guess (needs spec 005).
- Node names are stored as the caller's string; confirm the ownership rule for borrowed strings before markup
  lowering (phase 3) builds tables from parsed text (needs Bayān memory-model answer).
- Map kit.ui.node roles to ARIA, or widen the closed list of 30 (needs the owner, spec 001 open question).
- Bayān 0.4.4 enforces a particle on every labelled required parameter (BYN5006), though spec §10 (Q1312) lets a
  parameter use its own name; APIs are shaped around particles until the compiler follows the spec (Bayān gap).
- Bayān gap: no tuple destructuring in `let` (`let (a, b) = f()`); `kit.ui.text` `decodeAt` packs two values into an i64 instead. Revisit when Bayān has it.
- kit.ui.text `graphemes(text)` as a `for`-able, allocation-free view (spec 002). Needs Bayān: a struct cannot hold a borrowed `ReadOnlySpan<u8>` in 0.4.4 (BYN3001); `graphemeEnd(text, from:)` stands in
- Bayān gap: 0.4.4 rejects a non-particle label on a required parameter (BYN5008/BYN5006, e.g. `missing bool missing`), though spec §10 (revised 2026-12-04) says the label is "otherwise its own name"; kit.ui.text works around it with particles and small structs

## Dropped

Not doing, with the reason. Kept so the same idea does not get re-raised every quarter.

- (nothing yet)
