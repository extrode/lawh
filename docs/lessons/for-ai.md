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
- Bayān 0.4.4: every required parameter after the first needs a particle (`from to until through at by for as`); a plain name label is BYN5008 even though spec §10 allows it. `fail` and `out` are keywords. Constants are camelCase (`gcbZwj`, not `gcbZWJ`).
- Bayān 0.4.4: a struct cannot hold a `ReadOnlySpan<T>` (BYN3001), so no borrowing iterator structs; and a test that reads files needs `.fs` in package `capabilities` (BYN6004) — generate test data into `tests/*.test.byn` consts instead.
- `www.unicode.org` is refused by the ccc network policy (HTTP 403); Unicode data must be vendored from a machine that can reach it (`scripts/fetch-unicode.sh`).
- `bayan run file.byn -- --flag value` passes flags to `main(ReadOnlySpan<string> argv)`; a lib package's code must be in `src/<name>/` (scratch packages too).
- UAX #29 18.0.0 GB9c (rule 9.3 in GraphemeBreakTest.txt) is `InCB=Linker [InCB=Extend|InCB=Linker]* × InCB=Consonant`: no consonant before the linker, and some InCB=Linker scalars are letters (GCB Other). Code written from the 15.1–17.0 rule fails 10 lines. The test file's comments (`[9.3]`, `(Extend_ConjunctLinker)`) name the rule behind each × and ÷; read them before guessing.
- A "find a sure boundary, then scan" search is O(run) per call wherever the sure test is too cautious, and O(n²) for a walk. Decide each offset exactly with a bounded look-back instead, and test R9 with an operation count (`boundaryCost`) on hostile 64 KB inputs rather than with timing: a test needs a `clock` capability for timing, and a time bound is flaky anyway.
- Regional Indicator parity at an arbitrary offset needs the whole run; no bounded search is exact. kit.ui.text caps the look-back at 128 indicators, a documented tailoring.
- Perl replacements: write `${1}115F`, not `$1115F` (that is capture 1115); and never use `|` as the s/// delimiter on code containing `||`. Both corrupted files in this repo once; check `git diff` after every scripted edit.
- All `tests/*.test.byn` files compile as one module: two test files that each declare a helper of the same name (`struct Rng`) break every test after a merge. Give test helpers file-specific names (`FuzzRng`).
