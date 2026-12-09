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

## Later

Real, but needs a decision, a dependency, or more information first. Say which.

- Style resolution (spec 005) must mark children when an inherited value changes; the node table's walk only
  clears marks and does not guess (needs spec 005).
- Node names are stored as the caller's string; confirm the ownership rule for borrowed strings before markup
  lowering (phase 3) builds tables from parsed text (needs Bayān memory-model answer).
- Map kit.ui.node roles to ARIA, or widen the closed list of 30 (needs the owner, spec 001 open question).
- Bayān 0.4.4 enforces a particle on every labelled required parameter (BYN5006), though spec §10 (Q1312) lets a
  parameter use its own name; APIs are shaped around particles until the compiler follows the spec (Bayān gap).

## Dropped

Not doing, with the reason. Kept so the same idea does not get re-raised every quarter.

- (nothing yet)
