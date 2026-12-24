# Lessons for AI agents

Traps past sessions paid for. Binding rules: docs/constitution.md; workflow & owner prefs: AGENTS.md; naming/layout: docs/conventions.md.

Key: →2001 = error BYN2001.

Editing this file: rule first + code/symbol, no story/date, ≤ 2 lines, this shorthand. Section caps in headings: merge or drop before adding to a full one. Don't repeat AGENTS.md, conventions or code comments; one-file trap → `//` comment there. §1 is verified on the pinned B: on a pin bump re-check all, drop fixed, update heading.

## 1. Bayān 0.5.8 language & compiler (cap 38)

- Reserved, never as name/local/field/enum case/label: `checked out move select fail fails in with context byte long model`.
- Each required param after the object needs a particle label, each once: `from to until through at by for as` (`ref`/`move` too: `through ref`, `to move`); not `in into with of and keep within` (→5004/5006/5008).
- Name every `bool` arg (`restore(back: true)`, →2305); in `extern c` calls also every arg after a named one (→2304). A defaulted param may be labeled by name. Trust the pinned compiler over the spec.
- Discard: `let _ = f()` (`_ = f()` →2001, `x.removeLast()` too). Postfix `if` can't guard a `let`; `x unless a || b` →1022: `if !(a || b)`.
- `case a or b:`, not `case a, b:`; `case .a(let _) or .b` →2022 (two arms). Multi-line `switch =>` expr won't parse: if-chain.
- `let t = voidCall() catch switch {…}` →2025; assigning in a `catch switch` arm →1001: move the call into a helper that `return`s.
- `let (a, b) = f()` →1001, `t.0` won't parse: return named tuples (`(i32 width, i32 height)`, `t.width`). Split a unique tuple: `switch move t { case (let a, let b): … }`.
- Type-first: `i64 k`, not `k: i64` (→1043; calls still `k: x`). Module values need `()`: `Rgba red() => …` (→1012/1005). Struct literals may omit defaulted fields.
- No `public const` (→1001) or struct literal in `const` (→2219): use a fn, or private const w/ value in doc. Constants camelCase (`gcbZwj`).
- No overloads, even by param type; field & method can't share a name (→2006); enum statics →1001: put tables on a namespace struct. No `throw`: return a code or `fails`.
- No generic methods (→2022); public generic free fn →2001 from tests/: test in sibling `src/<module>/x.test.byn`. `where A : struct` →1003.
- Qualify imported free fns (`run.advance`, `control.uiFrame`); bare →2001. API tests/ must see: prefer `public static` on a struct.
- No re-exports: moving types to a new module → add its import to every user, generator-emitted imports too. Import cycle →2010 (`kit.css` imports `kit.ui.style`, never back).
- A field named like an imported module (`text`) shadows it in methods. `style.Compound { … }` won't parse & an aliased import hides that module's bare names: `type StyleCompound = style.Compound`.
- Bare `Task<I, O>` is Bayān's own (→2023); `run.Task<…>.make()` in an expr →1001: reach lawh's via `type` alias.
- Member names spell-checked per word (→5014): add domain words to `grammar` in package.byn.
- `bool` state query (`hasQueued`) must not take `ref this` (→5002) or spell `this` (→1061); `ref this` method named like a state (`shaped`) →5001: name the action.
- Struct holding `List`/`Arc` is unique: `let x = list[i]`, `var t = this`, lambda reading it →2780 (index in place); move out of field/element →2782 (`.take()`, `removeLast()`); `append(move x)`.
- More unique traps: `move` param is immutable (→2104); unique optional `.value.take()` →2788, `?? continue` →2780 (use `if let`); `List<T>.copy()` of elements holding `Text` →2784 (pass `.span`).
- A value type can't nest itself (use fixed optional fields, `Target.outer1..3`). No `ref` fields (→1004), no move out of `ref` param (→2782), no `ReadOnlySpan` in struct (→3001): hand state over w/ detach/attach.
- Result derived from a `ReadOnlySpan` param or `ref` to a local borrows it (→3003 on return): return indices, or `.copy()` each element (generator's `List<string>` element too).
- A `string` a `ref this` interface method returns from a field (`names[row]`) borrows the conformer; error shows at caller (→3004/3005): `.copy()` before storing. Same for a list filled via `dyn ref` call (→3002).
- `ref this` call inside a borrowing call's arg (`idAt(attachNew(…))`), or nested field passed `ref` to a `dyn ref` call in a loop →3004: bind/read into a local. A span given to a `dyn` call must outlive it.
- Two fields of one struct passed `ref` to one call, or nested receiver (`ui.pipeline.renderer.setDamage(ref …)`) →3005: work in a `ref this` method. Interface method implemented by a `ref this` one says `ref this` (→2814).
- No mutable globals in a library: module `var` →2015, `@threadLocal var` →1069, `static var` →1004. Pass state in (`Table.make(tag:)`); count cost in a `ref this` field or private `ref i64` param (`dumpCounting`).
- Lambda w/ `ref` param: `(ref p) => …` (`p =>` →2853, `ref p =>` →2306). May capture `let`s, not a `var` (→2821) or a `let` holding `List` (→2780: pass a str, rebuild inside).
- Fn values: storing capturing lambda →3223, `dyn` fns →1004, lambda type w/ `fails` →2218, struct w/ fn field isn't sendable (→6017). Take work as a param; never store the closure.
- Fn type carries no `uses` (→1003); only `suspend` is enforced across one (→6005). Declare `uses suspend` up the whole call chain (→6002 names one fn per build).
- Pkg capabilities are `[.fs]`: body calling `Io.run` →6004, even in tests/; signature only declaring `uses process` is fine. Never add `.process` (every app inherits it); test process work from driver/.
- Strings leak: emitted C frees none (old values, `$"…"`, `Utf8.tryDecode`, `List<string>` elements). Never grow a str in a loop (100k-line probe hit 71.5 GB): `StrBuf` or list, join once; per event compare numbers.
- Other leaks: `let arena = Arena()` never freed (`using let`); nor an owned result passed straight into a call (`f(g())`): `let` it first.
- Missing: `List.insert` (append & swap), `List<u8> == List<u8>` (→2208), `string.split` (walk `.bytes`), channel `tryReceive`/`trySend` (sender bumps an `Arc(Atomic(i64))` count). `string` ≠ `Symbol` (`Symbol.intern`, →2832).
- Channels copy items both sides (100k strings: 1.2 ms in, 1.9 out); nothing moves out of a `Mutex` (→3002). Big results: `Arc(move value)`, only the handle crosses.
- Per-OS code: `extern c` blocks in file-level `comptime if Target.os is .macos`; callers' bodies in statement-level one w/ `else` stub on every target (→2902 names `wasm32`). `@link(os:)` alone still emits externs.
- In `comptime if` branches: no `public` type/const/method (→2006/2902; per-OS value = fn), no stub reusing a C name (→2009). Link a framework once: two `@link`s → dyld refuses the binary.
- `extern c` takes C types (`c_uchar`, not `u8`: →2881); compare `c_long`/`c_ulong` after `i64(…)` (→2883); crossing structs need `@cLayout`; data symbol = `c_void* name` (no `@cName`); no pointer out of the block (→1067: use `i64`).
- ``` fences in a `///` doc comment compile as code: describe API use inline.
- `close()` on a `Sender` read by `if let` from a field, then dropping the field: "channel sender dropped twice" (0.5.8). Keep it in a `List`: `links[0].report.close()`, then `links.clear()`.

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

## 3. Native truth (cap 15)

- `bayan test` & the fake host prove nothing about native pixels: before merging a control-layer change run scripts/ui-check-macos.sh or drive the real window (`--ui-script … --snapshot x.png`) & look at the PNG.
- Transcripts can match while layout is wrong: `cmp` PNGs at every script step. Bisect: build demo per commit (~30 s) & `md5` its snapshot. A golden differing while window & snapshot agree was missed.
- Screen-needing commands only via `bash scripts/with-screen.sh [--watching] <cmd>` (machine-wide lock; `--watching` keeps windows off-screen). Bare ui-check-macos.sh opens windows on owner's screen.
- Display asleep/screen locked → scaled clicks (`61.1 10.9` for `100 60`), every check unmet from one test on. with-screen.sh exits 4 if it happened mid-run; `caffeinate` doesn't stop a lock. A driver timeout names the tree it read.
- JXA: CF dictionary needs `ObjC.castRefToObject` before `deepUnwrap`, else every key is undefined (lock check always said unlocked). driver-check failing every case w/ `no window` = locked screen.
- AXWindows omits other Spaces: "0 nodes" in driver timeout = someone switched desktops mid-run (check `log show`, process Dock, "finished animating"). Off-screen windows join all Spaces for this.
- Release gates run the suite w/ `LAWH_OFFSCREEN`: before a release also run once under `with-screen.sh --watching`, not only bare.
- `runModal` panel can't be driven w/ display asleep: keys posted to pid reach an NSAlert, not a save panel (remote view service). `CGWindowListCopyWindowInfo` by pid shows what's on screen when AX shows nothing.
- Off-screen (`--watching`): `beginSheet:` moves parent on-screen, titled child brings one on, `runModal` centres, AX won't grow below screens; `screencapture -l` & hit-tests fail; `CGEventPostToPid` keys arrive.
- `LAWH_DAMAGE_CHECK=1` redraws each damage-only frame whole & compares; diff → stderr, exit 3 at quit. Use when touching recording, extents or damage (ui-check sets it).
- ui-check: `wait:` in a native case breaks window-vs-snapshot log check (real elapsed times): give frames w/ resizes. `--write` rewrites every golden it passes: restore others w/ `git checkout --`.
- Driver input is real: press ≤ 3 pt from an edge or in 12 pt bottom corner resizes the window (driver-check skips those). Element frames are screen points: subtract the `role: "window"` element's x & y.
- Synthetic `resize:` never enters AppKit live-resize: test w/ held drag (scripts/driver-resize-macos.sh). Undrawn strips show only in a recording (scripts/ax/fling.swift, `LAWH_UNDRAWN=1`, `LAWH_SLOW_FRAME=1`).
- Leaks: `MallocStackLogging=1 leaks --atExit [--list] -- <bin …>`, group by last .byn frames; pools: `OBJC_DEBUG_MISSING_POOLS=YES`. perf-check's bytes/event include `--ui-script` parsing.
- Profile before guessing: `sample <pid> 4` on a `--ui-script` run of a few thousand keys (plain `bayan build` has symbols; suspected resize work was 4/1,423 samples). Check pixels w/ `--snapshot` + `cmp`.
- Measure mac text behaviour w/ a ~20-line Swift `NSTextView` probe, don't reason about it.
- Screen-timing editors: blinking carets & always-repainting windows never "hold still": make caret solid, else stop at first frame (`ACT_FIRST=1`) & check saved file.

## 4. macOS / AppKit / CoreText (cap 10)

- CoreText returns NULL typesetter past ≈10,000 UTF-16 units (10,239 ok, 10,241 failed, macOS 26). Kit shapes in `shapeChunk` (4,096-byte) pieces; bound input on any new CoreText path over user text.
- Never pass text maybe starting w/ U+FEFF to raw `CFStringCreateWithBytes`: drops the BOM, shifting indexes by one. Kit uses `nativeStringOf`; `tools/native` builds from UTF-16 (`CFStringCreateWithCharacters`).
- ObjC method = stateless `@exportC` fn added w/ `class_addMethod`: state on the object (`objc_setAssociatedObject`), queue work for `poll`. Nil-able param is `c_void*?` in both, or it traps.
- AppKit live-resize loops inside `sendEvent:` until mouse-up, so a pull loop draws nothing then; host resizes per drag itself (`NativeHost.grab`/`follow`). macOS 26 zones: 3 pt in from edge, 10–12 pt bottom corner.
- `postEvent:atStart:` of an app-defined event from a compute thread wakes main's wait (100/100, ~6 ms apart, worst 9.7). Fiber timers don't shorten the AppKit wait; only a posted event does.
- Never call `NSSharingServicePicker` or other tracking-loop UI from an unattended native run: waits for the pointer.
- Shifted menu chord needs the shifted twin (`G`, `{`) in item & both NSEvent char fields, else AppKit picks unshifted (`G`/`g` → ⌘G). Map back to canonical chord name in `Native.keyEvent`.
- ICU links from `libicucore` w/ lawh's own `extern c` decls under `comptime if Target.os is .macos`.

## 5. Kit internals across files (cap 12)

- Page = `ui.column(to: ui.root)`: kit pads only `window > .column`. Growing column holding a scroll view needs `min-block-size: 0` (flex item's auto minimum = content height).
- Label text is placed by its own paragraph's direction (`TextShaper.place`), not `text-align` (parsed, never applied) or parent `direction`: keep labels at own width; extra columns out of flow.
- `position: relative` paints after in-flow boxes: positioning a control reorders demo transcripts (testdata/demo/*.txt), not the picture.
- `pipeline.setRuns` overwrites every run's colour w/ node ink: multi-colour label calls `renderer.setRuns` itself. Declare `setRects` bands as damage (`setDamage`) before they shrink, or old bands stay.
- A driven run idling after its script must present or call `Platform.keepFrame` every turn, or it never ends.
- `kit.io` doesn't build for Windows: `kit.ui.control` must not import it (build-check `windows-x64` fails).
- Kit places grid scroll bars (`uiGridPlace`), not `scrollView`/`list` CSS: overlay-bar rules must name `table > scrollBar` too. Grid parts are hidden probe nodes under `table` (`control-grid-node` counts them).
- Grid scroll range: measure from assigned content size, not overflow (translating content can create overflow even after rows fit).
- `overflow: hidden` clips at padding box; a field's row label inherits `white-space: nowrap` from `textInput`.
- Changing gallery layout moves tests/ui-fuzz.test.byn A6's planted-failure seed: pick one whose shrink has no `wait:`.
- Arrows move visually by default (decision 012): logical-move tests set `.logical` on field (`setArrowStyle`) & view (`arrowStyle`). By hand, W2 makes digits after Arabic AN: `15%` shows `%15`.
- Copying a reference engine copies its bugs (Chromium & Firefox arrows loop at other-direction paragraphs): check held-key walk is monotone (tests/caret-walk.test.byn); time-limit each Playwright WebKit probe.

## 6. Repo & worker workflow (cap 10)

- After scripted edits (sed/perl/python) read `git diff` before commit. Perl: `${1}115F`, not `$1115F`; never `|` as delimiter on code containing `||`.
- `merge.conflictstyle` = `zdiff3`: hunks have a `||||||| <base>` section a `<<<<<<<…=======…>>>>>>>` regex leaves behind. `grep -F '|||||||'` after resolving.
- Two branches adding `grammar` to package.byn leave two blocks (→3100): merge into one, union words.
- Union resolve of work/todo.md revives deleted lines: grep for each side's removed lines.
- Never switch branches in main checkout while workers run; `git worktree add /tmp/x -b <branch> dev`.
- Gate commits on tests w/ `&&`, never `;`. Before a break-check, commit the fix (`git checkout --` drops it), remove only the short-cut line, test each cache invalidation event separately.
- Check worker claims (golden descriptions, expected values, "Neon reviewed it": pi workers have no Neon) before committing; a custom law summary ≠ `laws-check.js --run` verdict (≈25 min: `nohup`).
- Never run size/stress/adversarial probes on mb1 (inputs < 1 KB, `timeout 30`): use a Linux host under `systemd-run --user -p MemoryMax=4G`.
- Midad vs dirty lawh worktree: drop `rev:` from scratch copy's `Dep` (→2869) & symlink `.deps/lawh`.
