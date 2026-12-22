# Lessons for AI agents

Read before working here. Each line is a trap a past session paid for. Binding rules are in `docs/constitution.md`,
workflow and owner preferences in `AGENTS.md`, naming and layout in `docs/conventions.md`.

Rules for this file:
- Rule first, then the error code or symbol. No story, no date. At most 2 lines per entry.
- Each section has a cap (in its heading). Before adding to a full section, merge or drop an entry.
- Don't repeat `AGENTS.md`, `docs/conventions.md` or a code comment. A trap you only meet while editing one file goes
  in a plain `//` comment at that code instead.
- Section 1 is verified on the pinned Bayān. Every pin bump sweeps it: re-check each entry, drop what the new
  compiler fixed, and update the version in its heading.
- Learned a gotcha? Append one line to the right section.

## 1. Bayān 0.5.7: language and compiler (verified on 0.5.7; cap 38)

- Reserved, never a name, local, field, enum case or label: `checked out move select fail fails in with context byte
  long model`.
- Every required parameter after the object takes a particle label, each at most once: `from to until through at by
  for as` (`ref`/`move` ones too: `through ref`, `to move`). Not `in into with of and keep within` (BYN5004/5006/5008).
- A `bool` argument must be named (`restore(back: true)`, BYN2305), and in an `extern c` call every argument after a
  named one too (BYN2304). A defaulted parameter may be labeled by name. Trust the pinned compiler over the spec.
- Discard with `let _ = f()` (`_ = f()` is BYN2001, `x.removeLast()` too). Postfix `if` cannot guard a `let`;
  `x unless a || b` is BYN1022: write `if !(a || b)`.
- `case a or b:`, not `case a, b:`; `case .a(let _) or .b` is BYN2022 (two arms). A `switch =>` expression with
  continuation lines fails to parse: use an if-chain.
- `let t = voidCall() catch switch {…}` is BYN2025 and a `catch switch` arm that assigns is BYN1001: move the call into
  a helper that `return`s.
- `let (a, b) = f()` is BYN1001 and `t.0` does not parse: return named tuples (`(i32 width, i32 height)`, read
  `t.width`). Split a unique tuple with `switch move t { case (let a, let b): … }`.
- Declarations are type-first: `i64 k`, never `k: i64` (BYN1043; a call still says `k: x`). A module-level value needs
  `()`: `Rgba red() => …` (BYN1012/1005). A field with a default may be left out of struct literals.
- No `public const` (BYN1001) and no struct literal in a `const` (BYN2219): use a function, or a private const whose
  value the doc states. Constants are camelCase (`gcbZwj`).
- No overloads, by parameter type either; a field and a method cannot share a name (BYN2006). No statics in an `enum`
  (BYN1001): tables go on a namespace struct. No `throw`: return a code or use `fails`.
- No generic methods (BYN2022), and a public generic free function is BYN2001 from `tests/`: test it from a sibling
  `src/<module>/x.test.byn`. `where A : struct` is BYN1003.
- Call an imported module's free functions qualified (`run.advance`, `control.uiFrame`); bare is BYN2001. For a
  test-visible API in `tests/`, prefer a `public static` on a struct.
- No re-exports: moving types to a new module means adding its import to every user, generator-emitted imports too.
  An import cycle is BYN2010 (`kit.css` imports `kit.ui.style`, never back).
- A field named like an imported module (`text`) shadows the module in methods. `style.Compound { … }` does not parse
  and an aliased import hides that module's bare names: alias the type (`type StyleCompound = style.Compound`).
- Bare `Task<I, O>` is Bayān's own (BYN2023), and `run.Task<…>.make()` in an expression is BYN1001: reach Lawh's
  through a `type` alias.
- Member names are spell-checked word by word (BYN5014): add domain words to `grammar` in `package.byn`.
- A `bool` query named as state (`hasQueued`) must not take `ref this` (BYN5002) nor spell `this` (BYN1061); a `ref this`
  method named like a state (`shaped`) is BYN5001: name the action.
- A struct holding a `List` or `Arc` is unique: `let x = list[i]`, `var t = this` or a lambda reading it is BYN2780
  (index in place); moving out of a field or element is BYN2782 (`.take()`, `removeLast()`); `append(move x)`.
- More unique traps: a `move` parameter is immutable (BYN2104); `.value.take()` of a unique optional is BYN2788 and
  `?? continue` BYN2780 (use `if let`); `List<T>.copy()` of elements holding `Text` is BYN2784 (pass `.span`).
- A value type cannot nest itself (use fixed optional fields, `Target.outer1..3`). No `ref` fields (BYN1004), no move
  out of a `ref` parameter (BYN2782), no `ReadOnlySpan` in a struct (BYN3001): hand state over with detach/attach.
- A result derived from a `ReadOnlySpan` parameter or a `ref` to a local borrows it (BYN3003 on return): return
  indices, or `.copy()` each element (a generator's `List<string>` element too).
- A `string` that a `ref this` interface method returns from a field (`names[row]`) borrows the conformer, reported at
  the caller (BYN3004/3005): `.copy()` before storing. A list filled through a `dyn ref` call too (BYN3002).
- A `ref this` call inside a borrowing call's argument (`idAt(attachNew(…))`), or a nested field passed `ref` to a
  `dyn ref` call in a loop, is BYN3004: bind or read into a local. A span given to a `dyn` call must outlive it.
- Two fields of one struct going `ref` into one call, or a nested receiver (`ui.pipeline.renderer.setDamage(ref …)`),
  is BYN3005: work in a `ref this` method. An interface method that a `ref this` one implements says `ref this` (BYN2814).
- A library has no mutable globals: module `var` is BYN2015, `@threadLocal var` BYN1069, `static var` BYN1004. Pass
  state in (`Table.make(tag:)`); count cost in a `ref this` field or a private `ref i64` parameter (`dumpCounting`).
- A lambda with a `ref` parameter is `(ref p) => …` (`p =>` BYN2853, `ref p =>` BYN2306). It captures `let`s, not a
  `var` (BYN2821) nor a `let` holding a `List` (BYN2780: pass a string, rebuild inside).
- Function values: storing a capturing lambda is BYN3223, `dyn` functions BYN1004, a lambda type with `fails` BYN2218,
  a struct with a function field is not sendable (BYN6017). Take work as a parameter; never store the closure.
- A function type carries no `uses` (BYN1003) and only `suspend` is enforced across one (BYN6005). `uses suspend`
  must be declared up the whole call chain (BYN6002, one function reported per build).
- The package's capabilities are `[.fs]`: a body calling `Io.run` is BYN6004, even in `tests/`; a signature that only
  declares `uses process` is fine. Never add `.process` (every app would inherit it); test process work from `driver/`.
- Strings leak: the emitted C releases none (old values, `$"…"`, `Utf8.tryDecode`, `List<string>` elements). Never grow
  a string in a loop (a 100k-line probe hit 71.5 GB): `StrBuf` or a list, join once; per event, compare numbers.
- Other leaks: `let arena = Arena()` is never freed (`using let`); an owned result passed straight into a call
  (`f(g())`) is never freed: bind it with `let` first.
- Missing: `List.insert` (append and swap), `List<u8> == List<u8>` (BYN2208), `string.split` (walk `.bytes`), channel
  `tryReceive`/`trySend` (pair with an `Arc(Atomic(i64))` the sender bumps). A `string` is no `Symbol` (`Symbol.intern`, BYN2832).
- Per-OS code: `extern c` blocks in a file-level `comptime if Target.os is .macos`, callers' bodies in a statement-level
  one with an `else` stub declared on every target (BYN2902 names `wasm32`); `@link(os:)` alone still emits the externs.
- Inside a `comptime if` branch: no `public` type, const or method (BYN2006/2902; give a per-OS value as a function), no
  stub reusing a C name (BYN2009). Link a framework once: two `@link`s of it make dyld refuse the binary.
- `extern c` takes C types (`c_uchar`, not `u8`: BYN2881); compare a `c_long`/`c_ulong` after `i64(…)` (BYN2883); a crossing
  struct needs `@cLayout`; a data symbol is `c_void* name` (no `@cName`); no pointer out of the block (BYN1067: `i64`).
- A `///` doc comment containing ``` fences compiles as code: describe API use inline.

## 2. Build, test, goldens (cap 22)

- Verify with the pinned compiler: `B=$(bash scripts/install-bayan.sh) && "$B" test` (scripts take `BAYAN=$B`; never
  touch `~/.local/bin/bayan`). Kit API change: `bash scripts/build-check.sh`; per-OS code: `bash scripts/linux-check.sh`.
- `bayan check` at the root checks nothing ("checked lawh in 0.00s"). `bayan test --only <name>` matches test names and
  still compiles everything (~3.5 min, 20 errors shown at a time), same as a full run.
- Fast probes: `bayan check <file>` in a scratch dir with a copy of `package.byn` and one-file modules (~2 s), or
  `bash scripts/gen-goldens.sh embed testdata/golden/render /tmp/x.byn` or `bayan build tools/budget/main.byn` (~10 s).
- A tool call's timeout kills its background jobs: start `bayan test` with `nohup bash -c '…' > log &` and poll the log.
  Mutations in parallel: `git archive HEAD | tar -x -C /tmp/mutN`, absolute `bayan` path.
- All `tests/*.test.byn` are one module: give helpers file-specific names (`FuzzRng`), or a merge breaks every test.
  Any two `.byn` in one directory are one module; a tool run on its own starts with `#!`.
- Programs outside `src/` reach the kit by a symlink beside them (`kit -> ../../src/kit`, `demos -> ../../src/demos`).
  `bayan run x.byn -- --flag v` passes flags to `main(ReadOnlySpan<string> argv)`.
- `bayan build <file>` writes `./<entry dir name>` and prints `◆ built` on stdout: pass `-o tmp/…` and redirect.
  `--emit-c > x.c` shows what a construct costs (an empty `List` or its `.copy()` makes no heap call).
- A bench must prove it draws: `Renderer.render` skips empty damage, so print `recorded`/`order.length` per frame
  before trusting a time.
- Tests can't catch a panic: give the API a `fails` twin (`tryX(…) fails E`; `x` is `tryX(…) catch switch { E f =>
  Report.stop(f) }`) and assert its text via a helper returning `string`; or run it out of process (`check-panics.sh`).
- `bayan test` hides a passing test's `print` (needs `uses console`) and may blank a long one: run
  `out/safe/macos-arm64/lawh-test --test <n>`, `<n>` being the test's `case` in `out/safe/macos-arm64/c/main.c`.
- `@nightly` and `@cases(…)` stack; each case is its own process with a fresh 2 GB limit: split long runs into cases.
- Fibers under `bayan test`: `Fiber.yieldNow()` gives each ready fiber one turn; a positive `Fiber.sleep` runs them all
  until parked, then moves the virtual clock. Fibers share one thread: a timer fiber can't catch a spin.
- A fiber parked with nobody to wake it fails the test ("waits on `receive`…"), it does not hang: a `send` to a gone
  capacity-1 receiver, an executor holding its own sender (stop it with a sentinel), a `Sender` set to null unclosed.
- `bayan test` runs on `Io.Simulated` (`.compute` runs inline): to show the UI fiber turning while compute blocks, use
  `provide io: Io.Evented(workers: 1, compute: 2)`. A `scope(workers: .compute)` result returns on `ch.sender.share()`.
- `testdata/node/*.txt` reach the tests through `tools/node/gen-goldens.byn` → `tests/node-goldens-cases.test.byn`:
  rerun it after editing a golden.
- When image rendering changes, refresh UI and Look goldens together: only the full suite finds the image-bearing Look
  scenes that a UI-only regeneration misses.
- Fake-host scripts: Return is `text:0a`, Space `text:20`; `return` alone is no chord, only with ⌃⌥⌘. A view drawn with
  `FakeTextShaper` leaves no glyph runs in `UiTest.frames`: use `uiFrame(from:)` / `uiHandle(through:, as:)`.
- Never assert on time. Bound cost with an operation count on hostile inputs (`boundaryCost`, `Table.steps`); budget
  spans use thread CPU (`HandlerBudget.cpuNow()`): at load 30–70 a 4 ms frame reads 50–90 ms of wall time.
- `bayan format --input-forms` (pin bumps, old branches) does not touch text generators emit: fix their literals, run
  every freshness check; `rg 'const [^ "]+: [^ "=]+ = ' tools` finds leftovers.
- A cancelled `CancelSource` reports cancelled even inside `shield` (seen on 0.5.3): to test a generation check, let
  the older job finish before starting the newer one.

## 3. Native truth (cap 15)

- `bayan test` and the fake host prove nothing about native pixels. Before merging a control-layer change, run
  `scripts/ui-check-macos.sh`, or drive the real window (`--ui-script … --snapshot x.png`) and look at the PNG.
- Transcripts can match while the layout is wrong: `cmp` PNGs at every script step. Bisect by building the demo per
  commit (~30 s) and `md5`-ing its snapshot; a golden that differs while window and snapshot agree was missed.
- Run every screen-needing command through `bash scripts/with-screen.sh [--watching] <cmd>` (a machine-wide lock;
  `--watching` keeps windows off-screen). Bare, `ui-check-macos.sh` opens its windows on the owner's screen.
- Display asleep or screen locked: scaled clicks (`61.1 10.9` for `100 60`), "no line from the app in ~4500 ms". Check
  `pmset -g assertions`, `pmset -g log | grep "Display is turned"`, the lock; wrap in `caffeinate -dimsu`.
- A `runModal` panel can't be driven with the display asleep: keys posted to the pid reach an NSAlert, not a save panel
  (a remote view service). `CGWindowListCopyWindowInfo` by pid shows what is on screen when AX shows nothing.
- Off-screen (`--watching`): `beginSheet:` moves the parent on-screen, a titled child brings one on, `runModal` centres,
  AX won't grow below the screens; `screencapture -l` and hit-tests fail; `CGEventPostToPid` keys arrive.
- `LAWH_DAMAGE_CHECK=1` redraws each damage-only frame whole and compares: a difference prints on stderr and the app exits
  3 at quit. Use it when touching recording, extents or damage (ui-check sets it).
- ui-check: `wait:` in a native case breaks the window-vs-snapshot log check (real elapsed times): give frames with
  resizes. `--write` rewrites every golden it passes: restore the others with `git checkout --`.
- Driver input is real: a press within 3 pt of an edge or in a 12 pt bottom corner resizes the window (driver-check skips
  such cases). Element frames are screen points: subtract the `role: "window"` element's x and y.
- Synthetic `resize:` never enters AppKit's live-resize loop: check with a held drag (`scripts/driver-resize-macos.sh`);
  undrawn strips show only in a recording (`scripts/ax/fling.swift`, `LAWH_UNDRAWN=1`, `LAWH_SLOW_FRAME=1`).
- Leaks: `MallocStackLogging=1 leaks --atExit [--list] -- <bin …>`, grouped by the last `.byn` frames; pools with
  `OBJC_DEBUG_MISSING_POOLS=YES`. perf-check's bytes per event count `--ui-script` parsing too.
- Profile before acting on a guess: `sample <pid> 4` on a `--ui-script` run of a few thousand keys (symbols are in a
  plain `bayan build`); the suspected resize work was 4 of 1,423 samples. Check pixels with `--snapshot` + `cmp`.
- Measure mac text behaviour with a ~20-line Swift `NSTextView` probe rather than reasoning about it.
- Screen-timing editors: blinking carets and always-repainting windows never "hold still": set the caret solid, else
  stop at the first frame (`ACT_FIRST=1`) and check the effect in the saved file.

## 4. macOS / AppKit / CoreText (cap 10)

- CoreText makes no typesetter (NULL) past about 10,000 UTF-16 units (10,239 worked, 10,241 failed, macOS 26). The kit
  shapes in `shapeChunk` (4,096-byte) pieces; any new CoreText path over user text must bound its input too.
- Never pass text that may start with U+FEFF to a raw `CFStringCreateWithBytes`: it drops that BOM and every index
  shifts by one. The kit uses `nativeStringOf`; `tools/native` builds from UTF-16 (`CFStringCreateWithCharacters`).
- An ObjC method is a stateless `@exportC` function added with `class_addMethod`: state on the object
  (`objc_setAssociatedObject`), work queued for `poll`. A nil-able parameter is `c_void*?` in both, or it traps.
- AppKit's live-resize loop runs inside `sendEvent:` until mouse-up, so a pull loop draws nothing then; the host resizes
  per drag itself (`NativeHost.grab`/`follow`). Zones on macOS 26: 3 pt in from an edge, a 10–12 pt bottom corner.
- `postEvent:atStart:` of an application-defined event from a compute thread wakes the main thread's wait: 100/100
  posts arrived, ~6 ms apart, worst 9.7 ms. Fiber timers do not shorten the AppKit wait; only a posted event does.
- Never call `NSSharingServicePicker` or other tracking-loop UI from an unattended native run: it waits for the pointer.
- ICU links from `libicucore` with Lawh's own `extern c` declarations under `comptime if Target.os is .macos`.

## 5. Kit internals that cross files (cap 12)

- A page is `ui.column(to: ui.root)`: the kit pads only `window > .column`. A growing column holding a scroll view needs
  `min-block-size: 0` (a flex item's automatic minimum is its content height).
- A label's text is placed by its own paragraph's direction (`TextShaper.place`), not by `text-align` (parsed, never
  applied) nor the parent's `direction`: keep labels at their own width; put extra columns out of flow.
- `position: relative` paints after in-flow boxes, so making a control positioned reorders demo transcripts
  (`testdata/demo/*.txt`) without changing the picture.
- `pipeline.setRuns` overwrites every run's colour with the node's ink: a multi-colour label calls `renderer.setRuns`
  itself. Declare `setRects` bands as damage (`setDamage`) before they shrink, or the old bands stay on screen.
- A driven run that idles after its script must present or call `Platform.keepFrame` every turn, or it never ends.
- `kit.io` does not build for Windows: `kit.ui.control` must not import it (build-check's `windows-x64` build fails).
- A grid's scroll bars are placed by the kit (`uiGridPlace`), not by `scrollView`/`list` CSS: an overlay-bar rule must
  name `table > scrollBar` too. Grid parts are hidden probe nodes under `table` (`control-grid-node` counts them).
- `overflow: hidden` clips at the padding box; a field's row label inherits `white-space: nowrap` from `textInput`.
- Changing the gallery's layout moves `tests/ui-fuzz.test.byn` A6's planted-failure seed: pick one whose shrink has
  no `wait:`.
- Arrows move visually by default (decision 012): a test of logical moves sets `.logical` on its field
  (`setArrowStyle`) and view (`arrowStyle`). By hand, W2 makes digits after Arabic AN: `15%` shows as `%15`.
- Copying a reference engine copies its bugs (Chromium and Firefox arrows loop at a paragraph of the other direction):
  check a held key's walk is monotone (`tests/caret-walk.test.byn`); run each Playwright WebKit probe with a time limit.

## 6. Repo and worker workflow (cap 10)

- After any scripted edit (sed, perl, python), read `git diff` before committing. Perl: `${1}115F`, not `$1115F`; never
  `|` as the delimiter on code containing `||`. This file lost a lesson that way.
- `merge.conflictstyle` is `zdiff3`: a hunk has a `||||||| <base>` section, and a regex on `<<<<<<< … ======= …
  >>>>>>>` alone leaves the base marker in the file. Run `grep -F '|||||||'` after resolving.
- Two branches adding `grammar` to `package.byn` leave two blocks (BYN3100): merge them into one, union the words.
- A union resolve of `work/todo.md` brings back lines a branch deleted: grep for each side's removed lines after.
- Never switch branches in the main checkout while workers run; use `git worktree add /tmp/x -b <branch> dev`.
- Gate commits on tests with `&&`, never `;`. Before a break-check, commit the fix (`git checkout --` drops it), remove
  only the short-cut line, and test each invalidation event of a cache on its own.
- Check a worker's claims (golden descriptions, expected values) before committing them; a custom law summary is not
  the `laws-check.js --run` verdict.
- Size, stress and adversarial probes never run on mb1 (inputs under 1 KB, `timeout 30`): run them on a Linux host
  under `systemd-run --user -p MemoryMax=4G`.
- Midad against a dirty Lawh worktree: drop `rev:` from the scratch copy's `Dep` (BYN2869) and symlink `.deps/lawh`.
