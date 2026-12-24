# Lessons for AI agents

Read before working here: each line is a trap a past session paid for. Binding rules: docs/constitution.md; workflow &
owner preferences: AGENTS.md; naming & layout: docs/conventions.md.

Rules for this file:
- Rule first, then error code or symbol; no story, no date; ≤ 2 lines per entry.
- Each section has a cap (in its heading): merge or drop an entry before adding to a full one.
- Don't repeat AGENTS.md, docs/conventions.md or a code comment; a trap met only while editing one file → a plain `//`
  comment there.
- Section 1 is verified on the pinned Bayān. Every pin bump: re-check each entry, drop what the compiler fixed, update
  the version in the heading.
- Learned a gotcha? Append one line to the right section.

## 1. Bayān 0.5.8: language and compiler (verified on 0.5.8; cap 38)

- Reserved, never a name, local, field, enum case or label:
  `checked out move select fail fails in with context byte long model`.
- Each required param after the object needs a particle label, each used once: `from to until through at by for as`
  (`ref`/`move` too: `through ref`, `to move`); not `in into with of and keep within` (BYN5004/5006/5008).
- Name every `bool` arg (`restore(back: true)`, BYN2305); in an `extern c` call, also every arg after a named one
  (BYN2304). A defaulted param may be labeled by name. Trust the pinned compiler over the spec.
- Discard w/ `let _ = f()` (`_ = f()` → BYN2001, `x.removeLast()` too). Postfix `if` can't guard a `let`;
  `x unless a || b` → BYN1022: write `if !(a || b)`.
- Write `case a or b:`, not `case a, b:`; `case .a(let _) or .b` → BYN2022 (two arms). A multi-line `switch =>`
  expression won't parse: use an if-chain.
- `let t = voidCall() catch switch {…}` → BYN2025; a `catch switch` arm that assigns → BYN1001: move the call into a
  helper that `return`s.
- `let (a, b) = f()` → BYN1001; `t.0` won't parse: return named tuples (`(i32 width, i32 height)`, read `t.width`).
  Split a unique tuple w/ `switch move t { case (let a, let b): … }`.
- Declare type-first: `i64 k`, not `k: i64` (BYN1043; calls still say `k: x`). Module-level values need `()`:
  `Rgba red() => …` (BYN1012/1005). Struct literals may omit defaulted fields.
- No `public const` (BYN1001), no struct literal in a `const` (BYN2219): use a fn, or a private const w/ its value in
  the doc. Constants are camelCase (`gcbZwj`).
- No overloads, by param type either; a field & method can't share a name (BYN2006). No statics in an `enum` (BYN1001):
  put tables on a namespace struct. No `throw`: return a code or use `fails`.
- No generic methods (BYN2022); a public generic free fn → BYN2001 from tests/: test it from a sibling
  src/<module>/x.test.byn. `where A : struct` → BYN1003.
- Call an imported module's free fns qualified (`run.advance`, `control.uiFrame`); bare → BYN2001. For API that tests/
  must see, prefer a `public static` on a struct.
- No re-exports: when moving types to a new module, add its import to every user, generator-emitted imports too. Import
  cycle → BYN2010 (`kit.css` imports `kit.ui.style`, never back).
- A field named like an imported module (`text`) shadows it in methods. `style.Compound { … }` won't parse & an aliased
  import hides that module's bare names: use `type StyleCompound = style.Compound`.
- Bare `Task<I, O>` is Bayān's own (BYN2023) & `run.Task<…>.make()` in an expression → BYN1001: reach Lawh's via a
  `type` alias.
- Member names are spell-checked per word (BYN5014): add domain words to `grammar` in package.byn.
- A `bool` state query (`hasQueued`) must not take `ref this` (BYN5002) nor spell `this` (BYN1061); a `ref this` method
  named like a state (`shaped`) → BYN5001: name the action.
- A struct holding a `List` or `Arc` is unique: `let x = list[i]`, `var t = this` or a lambda reading it → BYN2780
  (index in place); moving out of a field/element → BYN2782 (`.take()`, `removeLast()`); `append(move x)`.
- More unique traps: a `move` param is immutable (BYN2104); `.value.take()` of a unique optional → BYN2788,
  `?? continue` → BYN2780 (use `if let`); `List<T>.copy()` of elements holding `Text` → BYN2784 (pass `.span`).
- A value type can't nest itself (use fixed optional fields, `Target.outer1..3`). No `ref` fields (BYN1004), no move out
  of a `ref` param (BYN2782), no `ReadOnlySpan` in a struct (BYN3001): hand state over w/ detach/attach.
- A result derived from a `ReadOnlySpan` param or a `ref` to a local borrows it (BYN3003 on return): return indices, or
  `.copy()` each element (a generator's `List<string>` element too).
- A `string` a `ref this` interface method returns from a field (`names[row]`) borrows the conformer; the error shows at
  the caller (BYN3004/3005): `.copy()` before storing. Same for a list filled via a `dyn ref` call (BYN3002).
- A `ref this` call inside a borrowing call's arg (`idAt(attachNew(…))`), or a nested field passed `ref` to a `dyn ref`
  call in a loop → BYN3004: bind or read into a local. A span given to a `dyn` call must outlive it.
- Two fields of one struct passed `ref` to one call, or a nested receiver (`ui.pipeline.renderer.setDamage(ref …)`) →
  BYN3005: work in a `ref this` method. An interface method implemented by a `ref this` one says `ref this` (BYN2814).
- No mutable globals in a library: module `var` → BYN2015, `@threadLocal var` → BYN1069, `static var` → BYN1004. Pass
  state in (`Table.make(tag:)`); count cost in a `ref this` field or a private `ref i64` param (`dumpCounting`).
- A lambda w/ a `ref` param is `(ref p) => …` (`p =>` → BYN2853, `ref p =>` → BYN2306). It may capture `let`s, but not a
  `var` (BYN2821) nor a `let` holding a `List` (BYN2780: pass a str, rebuild inside).
- Fn values: storing a capturing lambda → BYN3223, `dyn` fns → BYN1004, lambda type w/ `fails` → BYN2218, struct w/ a fn
  field isn't sendable (BYN6017). Take work as a param; never store the closure.
- A fn type carries no `uses` (BYN1003); only `suspend` is enforced across one (BYN6005). Declare `uses suspend` up the
  whole call chain (BYN6002 names one fn per build).
- Pkg capabilities are `[.fs]`: a body calling `Io.run` → BYN6004, even in tests/; a signature that only declares
  `uses process` is fine. Never add `.process` (every app would inherit it); test process work from driver/.
- Strings leak: emitted C frees none (old values, `$"…"`, `Utf8.tryDecode`, `List<string>` elements). Never grow a str
  in a loop (a 100k-line probe hit 71.5 GB): `StrBuf` or a list, join once; per event, compare numbers.
- Other leaks: `let arena = Arena()` is never freed (use `using let`); nor is an owned result passed straight into a
  call (`f(g())`): bind it w/ `let` first.
- Missing: `List.insert` (append & swap), `List<u8> == List<u8>` (BYN2208), `string.split` (walk `.bytes`), channel
  `tryReceive`/`trySend` (sender bumps an `Arc(Atomic(i64))` count). `string` ≠ `Symbol` (`Symbol.intern`, BYN2832).
- A channel copies its item on both sides (100k strings: 1.2 ms in, 1.9 ms out), and nothing moves out of a `Mutex`
  (BYN3002). Send big results as `Arc(move value)`: only the handle crosses.
- Per-OS code: `extern c` blocks in a file-level `comptime if Target.os is .macos`; callers' bodies in a statement-level
  one w/ an `else` stub on every target (BYN2902 names `wasm32`). `@link(os:)` alone still emits the externs.
- In a `comptime if` branch: no `public` type, const or method (BYN2006/2902; give a per-OS value as a fn), no stub
  reusing a C name (BYN2009). Link a framework once: two `@link`s of it → dyld refuses the binary.
- `extern c` takes C types (`c_uchar`, not `u8`: BYN2881); compare `c_long`/`c_ulong` after `i64(…)` (BYN2883); crossing
  structs need `@cLayout`; data symbol = `c_void* name` (no `@cName`); no pointer out of the block (BYN1067: use `i64`).
- A `///` doc comment w/ ``` fences compiles as code: describe API use inline.
- `close()` on a `Sender` read by `if let` from a field, then dropping the field: "channel sender dropped twice"
  (0.5.8). Keep it in a `List`: `links[0].report.close()`, then `links.clear()`.

## 2. Build, test, goldens (cap 22)

- Verify w/ the pinned compiler: `B=$(bash scripts/install-bayan.sh) && "$B" test` (scripts take `BAYAN=$B`; never touch
  `~/.local/bin/bayan`). Kit API change: `bash scripts/build-check.sh`; per-OS code: `bash scripts/linux-check.sh`.
- `bayan check` at the root checks nothing ("checked lawh in 0.00s"). `bayan test --only <name>` matches test names &
  still compiles everything (~3.5 min, 20 errors shown at a time), like a full run.
- Fast probes: `bayan check <file>` in a scratch dir w/ a copy of package.byn & one-file modules (~2 s);
  `bash scripts/gen-goldens.sh embed testdata/golden/render /tmp/x.byn` or `bayan build tools/budget/main.byn` (~10 s).
- A tool call's timeout kills its background jobs: start `bayan test` w/ `nohup bash -c '…' > log &`, poll the log.
  Parallel mutations: `git archive HEAD | tar -x -C /tmp/mutN`, absolute `bayan` path.
- All tests/*.test.byn are one module: give helpers file-specific names (`FuzzRng`) or a merge breaks every test. Any
  two .byn in one dir are one module; a standalone tool starts w/ `#!`.
- Programs outside src/ reach the kit via a symlink beside them (`kit -> ../../src/kit`, `demos -> ../../src/demos`).
  `bayan run x.byn -- --flag v` passes flags to `main(ReadOnlySpan<string> argv)`.
- `bayan build <file>` writes `./<entry dir name>` & prints `◆ built` on stdout: pass `-o tmp/…`, redirect stdout.
  `--emit-c > x.c` shows a construct's cost (an empty `List` or its `.copy()` makes no heap call).
- A bench must prove it draws: `Renderer.render` skips empty damage; print `recorded`/`order.length` per frame before
  trusting a time.
- Tests can't catch panics: put the logic in a twin `tryX(…) fails E`, make `x` = `tryX(…) catch switch { E f =>
  Report.stop(f) }`, and assert the twin's error text via a `string`-returning helper; or use check-panics.sh.
- `bayan test` hides a passing test's `print` (needs `uses console`) & may blank a long one: run
  `out/safe/macos-arm64/lawh-test --test <n>`, `<n>` = the test's `case` in `out/safe/macos-arm64/c/main.c`.
- `@nightly` & `@cases(…)` stack; each case is its own process w/ a fresh 2 GB limit: split long runs into cases.
- Under `bayan test`, `Fiber.yieldNow()` gives each ready fiber one turn; a positive `Fiber.sleep` runs all until
  parked, then advances the virtual clock. Fibers share one thread: a timer fiber can't catch a spin.
- A fiber parked w/ nobody to wake it fails the test ("waits on `receive`…"); it doesn't hang. Causes: `send` to a
  gone capacity-1 receiver; an executor holding its own sender (stop it w/ a sentinel); a `Sender` nulled unclosed.
- `bayan test` uses `Io.Simulated` (`.compute` runs inline): to show the UI fiber turning while compute blocks, use
  `provide io: Io.Evented(workers: 1, compute: 2)`. `scope(workers: .compute)` results return on `ch.sender.share()`.
- testdata/node/*.txt reach tests via tools/node/gen-goldens.byn → tests/node-goldens-cases.test.byn: rerun it after
  editing a golden.
- Image rendering changed → refresh UI & Look goldens together: only the full suite finds image-bearing Look scenes a
  UI-only regeneration misses.
- Fake-host scripts: Return is `text:0a`, Space `text:20`; `return` alone is no chord, only w/ ⌃⌥⌘. A view drawn w/
  `FakeTextShaper` leaves no glyph runs in `UiTest.frames`: use `uiFrame(from:)` / `uiHandle(through:, as:)`.
- Never assert on time: bound cost w/ an operation count on hostile inputs (`boundaryCost`, `Table.steps`). Budget spans
  use `HandlerBudget.charged`: at load 30–70 a 4 ms frame reads 50–90 ms wall, and CPU time grows as the clock drops.
- `bayan format --input-forms` (pin bumps, old branches) skips text that generators emit: fix their literals, run every
  freshness check; `rg 'const [^ "]+: [^ "=]+ = ' tools` finds leftovers.
- A cancelled `CancelSource` reports cancelled even inside `shield` (seen on 0.5.3): to test a generation check, let the
  older job finish before starting the newer one.
- `UiTest: over budget` on Windows: check `--jobs` first. Bayān 0.5.8 runs tests in parallel there; `--jobs 1` is ours.

## 3. Native truth (cap 15)

- `bayan test` & the fake host prove nothing about native pixels: before merging a control-layer change, run
  scripts/ui-check-macos.sh or drive the real window (`--ui-script … --snapshot x.png`) & look at the PNG.
- Transcripts can match while layout is wrong: `cmp` PNGs at every script step. Bisect by building the demo per commit
  (~30 s) & `md5`-ing its snapshot. A golden that differs while window & snapshot agree was missed.
- Run every screen-needing command via `bash scripts/with-screen.sh [--watching] <cmd>` (machine-wide lock; `--watching`
  keeps windows off-screen). Bare, ui-check-macos.sh opens windows on the owner's screen.
- Display asleep or screen locked → scaled clicks (`61.1 10.9` for `100 60`), every check unmet from one test on. `with-screen.sh`
  exits 4 when it happened mid-run; `caffeinate` does not stop a lock. A driver timeout names the tree it read.
- JXA: a CF dictionary needs `ObjC.castRefToObject` before `deepUnwrap`, or every key reads undefined (the lock check always said
  unlocked). `driver-check` failing every case with `no window` means a locked screen.
- AXWindows omits windows on other Spaces: "0 nodes" in a driver timeout = someone switched desktops mid-run. Off-screen
  windows join all Spaces for this. Switches: `log show`, process Dock, "finished animating".
- Release gates run the suite with `LAWH_OFFSCREEN` set: before a release, run it once under `with-screen.sh --watching`, not only bare.
- A `runModal` panel can't be driven w/ the display asleep: keys posted to the pid reach an NSAlert, not a save panel
  (remote view service). `CGWindowListCopyWindowInfo` by pid shows what's on screen when AX shows nothing.
- Off-screen (`--watching`): `beginSheet:` moves the parent on-screen, a titled child brings one on, `runModal` centres,
  AX won't grow below the screens; `screencapture -l` & hit-tests fail; `CGEventPostToPid` keys arrive.
- `LAWH_DAMAGE_CHECK=1` redraws each damage-only frame whole & compares; a diff prints on stderr & the app exits 3 at
  quit. Use it when touching recording, extents or damage (ui-check sets it).
- ui-check: `wait:` in a native case breaks the window-vs-snapshot log check (real elapsed times): give frames w/
  resizes. `--write` rewrites every golden it passes: restore the others w/ `git checkout --`.
- Driver input is real: a press ≤ 3 pt from an edge or in a 12 pt bottom corner resizes the window (driver-check skips
  such cases). Element frames are screen points: subtract the `role: "window"` element's x & y.
- Synthetic `resize:` never enters AppKit's live-resize loop: test w/ a held drag (scripts/driver-resize-macos.sh).
  Undrawn strips show only in a recording (scripts/ax/fling.swift, `LAWH_UNDRAWN=1`, `LAWH_SLOW_FRAME=1`).
- Find leaks w/ `MallocStackLogging=1 leaks --atExit [--list] -- <bin …>`, grouped by last .byn frames; pools w/
  `OBJC_DEBUG_MISSING_POOLS=YES`. perf-check's bytes per event include `--ui-script` parsing.
- Profile before acting on a guess: `sample <pid> 4` on a `--ui-script` run of a few thousand keys (plain `bayan build`
  has symbols); the suspected resize work was 4 of 1,423 samples. Check pixels w/ `--snapshot` + `cmp`.
- Measure mac text behaviour w/ a ~20-line Swift `NSTextView` probe, don't reason about it.
- Screen-timing editors: blinking carets & always-repainting windows never "hold still": make the caret solid, else stop
  at the first frame (`ACT_FIRST=1`) & check the saved file.

## 4. macOS / AppKit / CoreText (cap 10)

- CoreText makes no typesetter (NULL) past ≈ 10,000 UTF-16 units (10,239 worked, 10,241 failed, macOS 26). The kit
  shapes in `shapeChunk` (4,096-byte) pieces; any new CoreText path over user text must bound its input too.
- Never pass text that may start w/ U+FEFF to a raw `CFStringCreateWithBytes`: it drops that BOM, shifting every index
  by one. The kit uses `nativeStringOf`; `tools/native` builds from UTF-16 (`CFStringCreateWithCharacters`).
- An ObjC method is a stateless `@exportC` fn added w/ `class_addMethod`: keep state on the object
  (`objc_setAssociatedObject`), queue work for `poll`. A nil-able param is `c_void*?` in both, or it traps.
- AppKit's live-resize loop runs inside `sendEvent:` until mouse-up, so a pull loop draws nothing then; the host resizes
  per drag itself (`NativeHost.grab`/`follow`). Zones on macOS 26: 3 pt in from an edge, 10–12 pt bottom corner.
- `postEvent:atStart:` of an application-defined event from a compute thread wakes the main thread's wait: 100/100
  arrived, ~6 ms apart, worst 9.7 ms. Fiber timers don't shorten the AppKit wait; only a posted event does.
- Never call `NSSharingServicePicker` or other tracking-loop UI from an unattended native run: it waits for the pointer.
- A shifted menu chord needs the shifted twin (`G`, `{`) in the item and in both NSEvent character fields; else AppKit
  picks the unshifted item (`G`/`g` → ⌘G). Map back to the canonical chord name in `Native.keyEvent`.
- ICU links from `libicucore` w/ Lawh's own `extern c` declarations under `comptime if Target.os is .macos`.

## 5. Kit internals that cross files (cap 12)

- Build a page as `ui.column(to: ui.root)`: the kit pads only `window > .column`. A growing column holding a scroll view
  needs `min-block-size: 0` (a flex item's auto minimum is its content height).
- A label's text is placed by its own paragraph's direction (`TextShaper.place`), not by `text-align` (parsed, never
  applied) nor the parent's `direction`: keep labels at their own width; put extra columns out of flow.
- `position: relative` paints after in-flow boxes: making a control positioned reorders demo transcripts
  (testdata/demo/*.txt) w/o changing the picture.
- `pipeline.setRuns` overwrites every run's colour w/ the node's ink: a multi-colour label calls `renderer.setRuns`
  itself. Declare `setRects` bands as damage (`setDamage`) before they shrink, or old bands stay on screen.
- A driven run idling after its script must present or call `Platform.keepFrame` every turn, or it never ends.
- `kit.io` doesn't build for Windows: `kit.ui.control` must not import it (build-check's `windows-x64` build fails).
- The kit places a grid's scroll bars (`uiGridPlace`), not `scrollView`/`list` CSS: an overlay-bar rule must name
  `table > scrollBar` too. Grid parts are hidden probe nodes under `table` (`control-grid-node` counts them). Measure
  grid scroll range from its assigned content size, not from overflow: translating the content can create overflow
  even after its rows fit.
- `overflow: hidden` clips at the padding box; a field's row label inherits `white-space: nowrap` from `textInput`.
- Changing the gallery's layout moves tests/ui-fuzz.test.byn A6's planted-failure seed: pick one whose shrink has no
  `wait:`.
- Arrows move visually by default (decision 012): a test of logical moves sets `.logical` on its field (`setArrowStyle`)
  & view (`arrowStyle`). By hand, W2 makes digits after Arabic AN: `15%` shows as `%15`.
- Copying a reference engine copies its bugs (Chromium & Firefox arrows loop at a paragraph of the other direction):
  check a held key's walk is monotone (tests/caret-walk.test.byn); time-limit each Playwright WebKit probe.

## 6. Repo and worker workflow (cap 10)

- After any scripted edit (sed, perl, python), read `git diff` before commit. Perl: `${1}115F`, not `$1115F`; never `|`
  as delimiter on code containing `||`. This file lost a lesson that way.
- `merge.conflictstyle` is `zdiff3`: hunks have a `||||||| <base>` section; a regex on `<<<<<<< … ======= … >>>>>>>`
  alone leaves the base marker. Run `grep -F '|||||||'` after resolving.
- Two branches adding `grammar` to package.byn leave two blocks (BYN3100): merge into one, union the words.
- A union resolve of work/todo.md brings back lines a branch deleted: afterwards, grep for each side's removed lines.
- Never switch branches in the main checkout while workers run; use `git worktree add /tmp/x -b <branch> dev`.
- Gate commits on tests w/ `&&`, never `;`. Before a break-check, commit the fix (`git checkout --` drops it), remove
  only the short-cut line & test each invalidation event of a cache separately.
- Check a worker's claims (golden descriptions, expected values, "Neon reviewed it": pi workers have no Neon) before
  committing them; a custom law summary ≠ the `laws-check.js --run` verdict (≈25 min: run it under `nohup`).
- Never run size, stress or adversarial probes on mb1 (inputs < 1 KB, `timeout 30`): use a Linux host under
  `systemd-run --user -p MemoryMax=4G`.
- Midad vs a dirty Lawh worktree: drop `rev:` from the scratch copy's `Dep` (BYN2869) & symlink `.deps/lawh`.
