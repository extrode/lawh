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
