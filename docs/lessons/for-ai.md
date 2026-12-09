# Lessons Learned — for AI agents

READ THIS BEFORE STARTING WORK on this repo. Concrete, mistake-preventing facts an agent needs so
it does not repeat a past error. Distinct from docs/constitution.md (binding rules) — these are
hard-won gotchas.

When you (an agent) learn something that would have saved you a mistake — a build flag, a
non-obvious dependency, a trap in the codebase — APPEND it here (one terse imperative line) so the
next agent doesn't hit it. Keep entries true; delete stale ones.

- Bayān 0.4.4: every required parameter after the first needs a particle (`from to until through at by for as`); a plain name label is BYN5008 even though spec §10 allows it. `fail` and `out` are keywords. Constants are camelCase (`gcbZwj`, not `gcbZWJ`).
- Bayān 0.4.4: a struct cannot hold a `ReadOnlySpan<T>` (BYN3001), so no borrowing iterator structs; and a test that reads files needs `.fs` in package `capabilities` (BYN6004) — generate test data into `tests/*.test.byn` consts instead.
- `www.unicode.org` is refused by the ccc network policy (HTTP 403); Unicode data must be vendored from a machine that can reach it (`scripts/fetch-unicode.sh`).
- `bayan run file.byn -- --flag value` passes flags to `main(ReadOnlySpan<string> argv)`; a lib package's code must be in `src/<name>/` (scratch packages too).
