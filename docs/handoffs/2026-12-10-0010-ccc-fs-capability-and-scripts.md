# Brief (ccc): drop the package `.fs` capability; table-check and install scripts

**Branch:** `fix/fs-capability-scripts`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Spec 002 R8 / spec 001: the library must not hold `fs`. Today `package.byn` declares `capabilities: [.fs]` only
because `tests/node.test.byn` reads golden dumps from `testdata/node/` (Bayān 0.4.4 has no test-only capability).
The BiDi tests already solved this by generating their data into `tests/bidi-conformance-cases.test.byn`.

1. Generate the node goldens into a `tests/node-goldens-cases.test.byn` constants file with a small Bayān generator
   under `tools/` (same pattern as `tools/unicode/gen-bidi.byn`: deterministic, byte-identical reruns); change
   `tests/node.test.byn` to compare against those constants; set `capabilities: []`. If any other test or source
   still needs `fs`, say which and stop short of removing it. Keep `testdata/node/*.txt` as the generator's input.
   A `BAYAN_UPDATE`-style regeneration path must remain documented (a comment at the top of the generator).
2. `scripts/check-unicode-tables.sh`: also run `tools/unicode/gen-bidi.byn` into a temp dir and compare, and check
   `testdata/unicode/18.0.0/SHA256SUMS-bidi`; also run the new node-goldens generator and compare.
3. `tools/unicode/gen-bidi.byn:273-274` comment: make it true after step 1. Put back a one-line comment in
   `package.byn` if any capability remains.
4. `scripts/install-bayan.sh` hard-codes `linux-x64` (line 7). Pick the asset by `uname -s`/`uname -m`
   (`linux-x64`, `linux-arm64`, `macos-arm64`, `macos-x64`); check the asset names against the v0.4.4 release
   (`gh release view v0.4.4 --repo ikhbat-org/bayan --json assets` or the release page); never guess a name.
5. Remove the matching lines from `work/todo.md` (the `.fs` line under Now-ish, the two "merge of 002 fixes" LOWs).

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/lessons/for-ai.md`.
2. All tests must pass before and after (`"$bayan" test`, 90 before). Break-check: hand-edit one generated constant,
   the check script must fail; edit one golden input without regenerating, the check script must fail.
3. Source, generated files and tests in separate commits. Push.

## Report (last message)
Per the common file, plus: final `capabilities` line, test counts before/after, each break-check.
