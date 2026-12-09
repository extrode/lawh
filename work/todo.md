# Todo — Lawh

The unscheduled backlog: everything known to be worth doing that nobody has committed to a date.
Items enter here from anywhere (a review comment, an out-of-scope note, a bug found in passing)
and leave by being promoted into `status/next.md` or dropped with a reason.

Keep it honest rather than tidy. A backlog that only contains things someone intends to do is a
wish list; the value is in recording the ones nobody has got to yet.

## Now-ish

Small, clear, and could be picked up without a design decision.

- Vendor Unicode 18.0.0 for kit.ui.text: run `bash scripts/fetch-unicode.sh` where www.unicode.org is reachable, then `bayan run tools/unicode/gen-graphemes.byn`, commit, `bayan test` (spec 002; blocked in the ccc session, see docs/handoffs/2026-12-09-graphemes-width-result.md)
- Call `scripts/check-unicode-tables.sh` from CI once the tables are in (spec 002 R7 fresh-run, R8 imports)

## Later

Real, but needs a decision, a dependency, or more information first. Say which.

- kit.ui.text `graphemes(text)` as a `for`-able, allocation-free view (spec 002). Needs Bayān: a struct cannot hold a borrowed `ReadOnlySpan<u8>` in 0.4.4 (BYN3001); `graphemeEnd(text, from:)` stands in
- Bayān gap: 0.4.4 rejects a non-particle label on a required parameter (BYN5008/BYN5006, e.g. `missing bool missing`), though spec §10 (revised 2026-12-04) says the label is "otherwise its own name"; kit.ui.text works around it with particles and small structs

## Dropped

Not doing, with the reason. Kept so the same idea does not get re-raised every quarter.

- (nothing yet)
