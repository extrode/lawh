# Lessons for AI agents

Traps past sessions paid for. Binding rules: docs/constitution.md; workflow & owner prefs: AGENTS.md; naming/layout: docs/conventions.md.

Key: →2001 = error BYN2001.

Read the matching file before the work, not otherwise:

| Before you | Read |
|---|---|
| write or fix `.byn` code, or bump the Bayān pin | `for-ai-bayan.md` (§1) |
| run or judge anything on screen, touch `platform/`, AppKit, CoreText, Win32 or Direct2D | `for-ai-native.md` (§3, §4, §4b) |
| change layout, style, render, controls or demos under `src/kit/` | `for-ai-kit.md` (§5) |

Editing this file: rule first + code/symbol, no story/date, ≤ 2 lines, this shorthand. Section caps in headings: merge or drop before adding to a full one. Don't repeat AGENTS.md, conventions or code comments; one-file trap → `//` comment there. §1 (in `for-ai-bayan.md`) is verified on the pinned B: on a pin bump re-check all, drop fixed, update heading.

## 2. Build, test, goldens (cap 22)

- Use the pinned compiler: `B=$(bash scripts/install-bayan.sh) && "$B" test` (scripts take `BAYAN=$B`; never touch `~/.local/bin/bayan`). Kit API change: `bash scripts/build-check.sh`; per-OS code: `bash scripts/linux-check.sh`.
- `bayan check` at root checks nothing ("checked lawh in 0.00s"). `bayan test --only <name>` matches test names but still compiles all (~3.5 min, 20 errors per run), like a full run.
- Fast probes: `bayan check <file>` in a scratch dir w/ copy of package.byn & one-file modules (~2 s); `bash scripts/gen-goldens.sh embed testdata/golden/render /tmp/x.byn` or `bayan build tools/budget/main.byn` (~10 s).
- Tool-call timeout kills background jobs: `nohup bash -c 'bayan test …' > log &`, poll log. Parallel mutations: `git archive HEAD | tar -x -C /tmp/mutN`, absolute `bayan` path.
- tests/*.test.byn are one module: file-specific helper names (`FuzzRng`) or a merge breaks every test. Any two .byn in a dir are one module; standalone tool starts w/ `#!`.
- Programs outside src/ reach the kit via symlink beside them (`kit -> ../../src/kit`, `demos -> ../../src/demos`). `bayan run x.byn -- --flag v` → `main(ReadOnlySpan<string> argv)`.
- `bayan build <file>` writes `./<entry dir name>` & prints `◆ built` on stdout: `-o tmp/…`, redirect. `--emit-c > x.c` shows a construct's cost (empty `List` or its `.copy()` = no heap call).
- A bench must prove it draws: `Renderer.render` skips empty damage; print `recorded`/`order.length` per frame before trusting a time.
- Tests can't catch panics: logic in twin `tryX(…) fails E`, `x` = `tryX(…) catch switch { E f => Report.stop(f) }`, assert twin's error text via `string`-returning helper; or check-panics.sh.
- `bayan test` hides a passing test's `print` (needs `uses console`) & may blank a long one: run `out/safe/macos-arm64/lawh-test --test <n>`, `<n>` = test's `case` in `out/safe/macos-arm64/c/main.c`.
- `@nightly` & `@cases(…)` stack; each case = own process w/ fresh 2 GB limit: split long runs into cases.
- Under `bayan test` `Fiber.yieldNow()` gives each ready fiber one turn; positive `Fiber.sleep` runs all until parked, then advances virtual clock. One thread: a timer fiber can't catch a spin.
- A fiber parked w/ no waker fails the test ("waits on `receive`…"); it doesn't hang. Causes: `send` to gone capacity-1 receiver; executor holding own sender (stop w/ sentinel); `Sender` nulled unclosed.
- `bayan test` uses `Io.Simulated` (`.compute` inline): to show UI fiber turning while compute blocks, `provide io: Io.Evented(workers: 1, compute: 2)`. `scope(workers: .compute)` results return on `ch.sender.share()`.
- testdata/node/*.txt reach tests via tools/node/gen-goldens.byn → tests/node-goldens-cases.test.byn: rerun after editing a golden.
- Image rendering changed → refresh UI & Look goldens together: only the full suite finds image-bearing Look scenes a UI-only regen misses.
- Fake-host scripts: Return = `text:0a`, Space `text:20`; `return` alone is no chord, only w/ ⌃⌥⌘. View drawn w/ `FakeTextShaper` leaves no glyph runs in `UiTest.frames`: use `uiFrame(from:)` / `uiHandle(through:, as:)`.
- Never assert on time: bound cost w/ op count on hostile input (`boundaryCost`, `Table.steps`). Budget spans use `HandlerBudget.charged`: at load 30–70 a 4 ms frame reads 50–90 ms wall, CPU time grows as clock drops.
- `bayan format --input-forms` (pin bumps, old branches) skips generator-emitted text: fix their literals, run every freshness check; `rg 'const [^ "]+: [^ "=]+ = ' tools` finds leftovers.
- A cancelled `CancelSource` reads cancelled even inside `shield` (seen 0.5.3): to test a generation check, let the older job finish before starting the newer.
- `UiTest: over budget` on Windows: check `--jobs`. Bayān 0.5.8 runs tests in parallel there; ours is `--jobs 1`.
- Never run concurrent `bayan` processes or `--mode debug` on 16 GB macOS: use default `safe` mode, `--jobs 4`, `BAYAN_CACHE_MAX_MB=8192 BAYAN_CC_TIMEOUT_S=1800`. Coverage: `bayan test --coverage --nightly` (without `--nightly`, minimums are not enforced).

## 6. Repo & worker workflow (cap 10)

- After scripted edits (sed/perl/python) read `git diff` before commit. Perl: `${1}115F`, not `$1115F`; never `|` as delimiter on code containing `||`.
- `merge.conflictstyle` = `zdiff3`: hunks have a `||||||| <base>` section a `<<<<<<<…=======…>>>>>>>` regex leaves behind. `grep -F '|||||||'` after resolving.
- Two branches adding `grammar` to package.byn leave two blocks (→3100): merge into one, union words.
- Union resolve of work/todo.md revives deleted lines: grep for each side's removed lines.
- Never switch branches in main checkout while workers run; `git worktree add .worktrees/x -b <branch> dev` (named branch, never detached HEAD; non-`@exportC` helpers cannot take `c_void*` → pass `i64` addr, and pass `ref` structs via methods to avoid →3005/→2780).
- Gate commits on tests w/ `&&`, never `;`. Before a break-check, commit the fix (`git checkout --` drops it), remove only the short-cut line, test each cache invalidation event separately.
- Check worker claims (golden descriptions, expected values, "Neon reviewed it": pi workers have no Neon) before committing; a custom law summary ≠ `laws-check.js --run` verdict (≈25 min: `nohup`).
- Never run size/stress/adversarial probes on mb1 (inputs < 1 KB, `timeout 30`): use a Linux host under `systemd-run --user -p MemoryMax=4G`.
- Midad vs dirty lawh worktree: drop `rev:` from scratch copy's `Dep` (→2869) & symlink `.deps/lawh`.
- `build-gen.byn` once went in stamped (`3d1d872b`) with a `git commit -a` after a demo build: restore it first; only the full suite's version test tells.
