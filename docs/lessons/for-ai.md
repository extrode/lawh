# Lessons Learned — for AI agents

READ THIS BEFORE STARTING WORK on this repo. Concrete, mistake-preventing facts an agent needs so
it does not repeat a past error. Distinct from docs/constitution.md (binding rules) — these are
hard-won gotchas.

When you (an agent) learn something that would have saved you a mistake — a build flag, a
non-obvious dependency, a trap in the codebase — APPEND it here (one terse imperative line) so the
next agent doesn't hit it. Keep entries true; delete stale ones.

- Bayān 0.4.4: `checked`, `out`, `move`, `select` are reserved words; do not use them as names, enum cases or locals.
- Bayān 0.4.4: every required parameter after the object needs a particle label (`from to until through at by for
  as`); a plain name label is BYN5006. Give extra values defaults to label them by name.
- Bayān 0.4.4: discard a result with `let _ = f()`; `_ = f()` is BYN2001. Postfix `if` cannot guard a `let`.
- Bayān 0.4.4: `case a, b:` does not parse; write `case a or b:`.
- Reading golden files in tests needs `.fs` in `package.byn` capabilities (BYN6004 otherwise).
- Bayān 0.4.4 checks every word of a member name (BYN5014); add domain words to `grammar` in `package.byn`.
- unicode.org is blocked by the cloud egress proxy (403 "no rule or network setting allows this host"); vendor Unicode files from a machine that can reach it.
- `package.byn` `capabilities: []` makes any test that reads `testdata/` fail with BYN6004, and `.fs` there would also open `fs` to the library (spec R8). Generate test data into a `tests/*-cases.test.byn` file instead: 0.4.4 has no test-scoped capability and no path deps.
- UCD files are not always in code point order (BidiMirroring.txt 18.0.0 line 505); sort any table you search by halves, and check the order in the generator.
- Two `.byn` files in one directory are one module; a generator under `tools/unicode/` must start with `#!` to run as its own program.
- Bayān 0.4.4: every parameter after the first needs a particle (`from`, `to`, `until`, `through`, `at`, `by`, `for`, `as`); `let (a, b) = f()` does not parse; `x.removeLast()` must be `let _ = x.removeLast()`.
- Before a break-check, commit the fix you are testing: `git checkout -- <file>` restores the last commit and silently drops uncommitted fixes.
- UAX #9 X10: sos/eos come from the X1–X8 embedding levels; keep them in a separate list, because I1–I2 of an earlier sequence rewrite the shared levels.
- Bayān 0.4.4: a sibling `src/<module>/x.test.byn` sees the module's private items (spec §20); `tests/*.test.byn` sees only the public API. Test private tables from the sibling.
- Merging two branches that each add `grammar` to `package.byn` leaves two blocks (BYN3100); merge them into one by hand.
