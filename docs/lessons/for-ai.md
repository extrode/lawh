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
- Tests read no files: `capabilities: []`, so `Io.readText` in a test is BYN6004. Node goldens live in `testdata/node/*.txt` and reach the tests through `tools/node/gen-goldens.byn` -> `tests/node-goldens-cases.test.byn`; rerun it after editing a golden.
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
- Bayān 0.4.4: every required parameter after the first needs a particle (`from to until through at by for as`); a plain name label is BYN5008 even though spec §10 allows it. `fail` and `out` are keywords. Constants are camelCase (`gcbZwj`, not `gcbZWJ`).
- Bayān 0.4.4: a struct cannot hold a `ReadOnlySpan<T>` (BYN3001), so no borrowing iterator structs; and a test that reads files needs `.fs` in package `capabilities` (BYN6004) — generate test data into `tests/*.test.byn` consts instead.
- `bayan run file.byn -- --flag value` passes flags to `main(ReadOnlySpan<string> argv)`; a lib package's code must be in `src/<name>/` (scratch packages too).
- UAX #29 18.0.0 GB9c (rule 9.3 in GraphemeBreakTest.txt) is `InCB=Linker [InCB=Extend|InCB=Linker]* × InCB=Consonant`: no consonant before the linker, and some InCB=Linker scalars are letters (GCB Other). Code written from the 15.1–17.0 rule fails 10 lines. The test file's comments (`[9.3]`, `(Extend_ConjunctLinker)`) name the rule behind each × and ÷; read them before guessing.
- A "find a sure boundary, then scan" search is O(run) per call wherever the sure test is too cautious, and O(n²) for a walk. Decide each offset exactly with a bounded look-back instead, and test R9 with an operation count (`boundaryCost`) on hostile 64 KB inputs rather than with timing: a test needs a `clock` capability for timing, and a time bound is flaky anyway.
- Regional Indicator parity at an arbitrary offset needs the whole run; no bounded search is exact. kit.ui.text caps the look-back at 128 indicators, a documented tailoring.
- Perl replacements: write `${1}115F`, not `$1115F` (that is capture 1115); and never use `|` as the s/// delimiter on code containing `||`. Both corrupted files in this repo once; check `git diff` after every scripted edit.
- All `tests/*.test.byn` files compile as one module: two test files that each declare a helper of the same name (`struct Rng`) break every test after a merge. Give test helpers file-specific names (`FuzzRng`).
- `scripts/install-bayan.sh` picks the asset by `uname`; take asset names and sums from the release's `SHA256SUMS` asset (`releases/download/v<ver>/SHA256SUMS`), never guess them. `gh release view` on ikhbat-org/bayan is refused from the cloud session; plain HTTPS to github.com works.
- Bayān 0.4.4: `@threadLocal var` at module level is BYN1069 and a non-`ref this` method cannot bump a field, so a cost count reaches only mutating methods; kit.ui.node counts in the private `Table.steps`, read by the sibling `src/kit/ui/node/node.test.byn`.
- A break-check of a cost fix must keep the counter: remove only the short-cut line, not the whole function body, or the revert drops the count with it and the test passes.
- Bayān 0.4.4: a new public free function in `kit.ui.text` may be BYN2001 "not defined" from `tests/` though `graphemeEnd` works; put it as a `public static` on a struct (`CaretLayout.stops`).
- `bayan build <file.byn>` writes the binary to the current directory, named after the entry's directory (`./bidi-caret`), and prints its `◆ built` line on stdout; pass `-o tmp/...` and redirect stdout in scripts.
- A test run chained with `;` before `git commit` commits and merges a failing test: gate commits with `&&` on the test command, or check its output first (2026-12-10, perf/style-rule-index).
- kit.css `ValueParser.convert` reads any `pct == 0` as points; a percentage that must survive as `0%` needs a flag on `Quant` (`folded`).
- Bayān 0.4.4: a struct field with a default (`bool rawBlock = false`) may be left out of struct literals, so a new `Key`/`Item` field does not touch every literal.
- A cache invalidated by several events (run, setStyle, tree edit) needs a test per event that reads between the edit and its run; otherwise an earlier bump masks a dropped one and the break-check passes (2026-12-10, perf/layout-anchor-cache).
- Bayān 0.4.4 has no clock or `bench` (§20, spec 028 is 0.5): time a change by copying the module into `tmp/<bench>/bench/kit/ui/<name>/` beside a `main.byn`, `bayan build bench/main.byn -o ../x`, and `time ./x` against a build of the old file. `--emit-c` (stdout) shows what a construct costs: an empty `List<T>()` is `{NULL,0,0,ctx}`, no heap call.
- Resolving a `work/todo.md` merge conflict by keeping both sides brings back lines a branch deleted (closed todo items reappear); after a union resolve, grep for each branch's removed lines (`git diff <pre-merge>..HEAD -- work/todo.md`) (2026-12-10).
- A user message that arrives mid-turn ("The user sent a new message while you were working") does not count as naming Fable for the worker's think class: its guard hook rejects the dispatch, and an Agent fable model override is blocked too (the guard also fires on the flag's literal text anywhere in a Bash command). Write the prompt to `tmp/` and hand the user a `!` line that runs the think worker on it (2026-12-10).
- Bayān 0.4.4: `List<T>` has no `insert`; build a random permutation by append and swap. A test run of a single changed sibling test can take 2+ minutes to compile; run long break-check batches with a longer timeout (2026-12-10, perf/render-order-cache).
- Bayān 0.4.4: a library module has no mutable state at all: `var x: Atomic<u32>` at module level is BYN2015 ("top-level statements only in the entry module") and `static var` in a struct is BYN1004. A process-wide counter must be passed in (kit.ui.node `Table.make(tag:)`).
- Bayān 0.4.4 cannot assert a panic in `bayan test`; check one out of process: a program in `tools/panics/` (with a `kit -> ../../src/kit` symlink, as `demo/bidi-caret/` has) run by `scripts/check-panics.sh`. Capture a signal-killed exit as `status=$( { "$bin" …; echo $?; } 2>/dev/null )`, or bash prints its own "Aborted" line (2026-12-10, test/node-bidi-gaps).
- A non-`ref this` method can still count its cost through a private `ref i64` parameter: the public method passes a local, the sibling test passes its own (kit.ui.node `dumpCounting`) (2026-12-10).
- Bayān 0.4.4: `BidiLine` has private index lists, so only a sibling `src/kit/ui/text/*.test.byn` can hand-build one (e.g. a run boundary inside a grapheme cluster).
- Bayān 0.4.4 `--emit-c`: `list.copy()` of an empty list makes no heap call (`if (l.len > 0)` guard), and `for x in s.field` aliases the list rather than copying it; an idle frame of lists like these allocates nothing (2026-12-10, perf/idle-render-early-return).
- Bayān 0.4.4 has no re-exports: moving types into a new module (`kit.ui.render.contract`) means adding its import to every file that names them, including import lines emitted by generators (`src/kit/css/emit.byn`, `tools/style/gen-goldens.byn`); `check-style.sh`/`check-style-goldens.sh` catch a stale one (2026-12-10).
- Bayān 0.4.4 has no `Atomic`, `Mutex` or `Cell` (BYN2002), so a field count reaches only `ref this` callers: to stop a read-only walk calling a lookup, make the lookup `ref this` and count it in `steps` (kit.ui.node `depth`); the read-only caller then fails to compile (BYN2115) (2026-12-10, test/harness-gaps).
- A bench whose damage misses the window measures nothing: `Renderer.render` skips `drawn` on empty damage. Make the window hold every node and print `recorded`/`order.length` per frame before trusting a time; and toggle a class on the leaf that has it (2026-12-10, perf/paint-order-reuse).
- Bayān 0.4.4: `in` is a keyword, so it cannot be a parameter label (`into` is not a particle either; use `at`); a `const` cannot hold a struct literal (BYN2219, use a function); `string` has no `split` (walk `.bytes`); a method named for a verb that changes `this` (`shaped`) is BYN5001; a demo directory must not hold a copy of `package.byn` (BYN1012) (2026-12-10, feat/first-window).
- Bayān 0.5.1: `Io.stdin.read(to: Untrusted(span))` returns `Untrusted<ReadOnlySpan<u8>>?` (null at end) and `uses suspend`, which every caller must declare up the chain (BYN6002, one function per build round); `idAt(attachNew(…))` is now BYN3004 (a `ref this` call inside a borrowing call's argument): bind the inner result with `let` first.
- Bayān land compiler (FFI build): particles are only from/to/until/through/at/by/for/as (`titled`, `scale`, `below` are BYN5008); no `public const` (BYN1001, use a function); a field and a method cannot share a name (BYN2006); `out` is a keyword; no `throw` (return a code); a struct holding a List is unique: `append(move x)`, and `let f = frames[0]` is an illegal copy (BYN2780), index instead; a struct crossing `extern c` needs `@cLayout` (2026-12-11, feat/p5-ui-tests).
- A posted NSEvent's mouse point goes through screen coordinates: a window still running its open (zoom) animation gives `locationInWindow` points off by up to 6 points that shrink run to run. A driven window sets `setAnimationBehavior:` 2 (None) before ordering front (2026-12-11, feat/p5-ui-tests).
