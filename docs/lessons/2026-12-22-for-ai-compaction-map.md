# for-ai.md compaction map (2026-12-22)

Where each entry of the old `docs/lessons/for-ai.md` went (old text: `git show 519a4c79^:docs/lessons/for-ai.md`). "L" is the old line number. S1–S6 are the new file's sections:
S1 Bayān language and compiler, S2 build/test/goldens, S3 native truth, S4 macOS/AppKit/CoreText, S5 kit internals,
S6 repo and worker workflow. "code" means an existing or new comment at that location; "new" marks a comment added in
this pass. Dropped entries name a reason: obsolete (no longer true on 0.5.7 or fixed in code) or worker.js (moved to
`~/.claude/docs/worker-workflow.md` earlier, per owner decision E).

| L | Old entry (first words) | Destination |
|---|---|---|
| 11 | 0.4.4: `checked`, `out`, `move`, `select` reserved | S1 keywords |
| 12 | every required parameter after the object needs a particle | S1 labels; defaults-as-name-labels → S1 bool entry |
| 14 | discard with `let _ = f()` | S1 discard |
| 15 | `case a, b:` does not parse | S1 case |
| 16 | Tests read no files: `capabilities: []` | Obsolete premise (package is `[.fs]`); node-golden generator fact → S2 |
| 17 | checks every word of a member name (BYN5014) | S1 grammar |
| 18 | unicode.org blocked by cloud egress proxy | code (new) scripts/fetch-unicode.sh:4 |
| 19 | `capabilities: []` makes tests reading testdata fail | Dropped, obsolete (`[.fs]`) |
| 20 | UCD files not always in code point order | code tools/unicode/gen-bidi.byn:196 and strict-order check :93 (already there) |
| 21 | Two `.byn` files in one directory are one module; `#!` | S2 one-module entry |
| 22 | every parameter after the first needs a particle; `let (a,b)`; `removeLast` | S1 labels, tuples, discard |
| 23 | Before a break-check, commit the fix | S6 break-check entry |
| 24 | UAX #9 X10 sos/eos from X1–X8 levels | code (new) src/kit/ui/text/bidi.byn:546 (doc at :545 already said it) |
| 25 | sibling `x.test.byn` sees private items | Dropped: duplicate of AGENTS.md table and docs/conventions.md "Test layout" |
| 26 | two branches each adding `grammar` → BYN3100 | S6 grammar merge |
| 27 | particle labels BYN5008; `fail`/`out`; camelCase constants | S1 labels, keywords, const entry |
| 28 | struct cannot hold `ReadOnlySpan` (BYN3001); `.fs` for file tests | S1 value-type entry; `.fs` half obsolete |
| 29 | `bayan run file.byn -- --flag`; lib code in `src/<name>/` | S2 symlink/run entry (`src/<name>/` is the package layout, AGENTS table) |
| 30 | UAX #29 GB9c rule 9.3 | code graphemes.byn:161 (already) + (new) graphemes.byn:232 (letters as linkers, test-file comments) |
| 31 | "find a sure boundary, then scan" is O(n²); test with op counts | code graphemes.byn:8–14 (already); op-count rule → S2 timing entry |
| 32 | Regional Indicator parity, 128 cap | code graphemes.byn:149 `regionalLimit` (already) |
| 33 | Perl `${1}115F`, `|` delimiter; check `git diff` | S6 scripted-edit entry (generalized) |
| 34 | all `tests/*.test.byn` one module; helper names | S2 one-module entry |
| 35 | install-bayan asset names from SHA256SUMS; `gh` refused in cloud | code (new) scripts/install-bayan.sh:8; cloud `gh` part dropped (cloud session, decision E) |
| 36 | `@threadLocal var` BYN1069; counts only in mutating methods | S1 no-globals |
| 37 | break-check of a cost fix must keep the counter | S6 break-check entry |
| 38 | new public free function BYN2001 from tests/ | S1 qualified-call / public static entry |
| 39 | `bayan build <file>` writes to cwd, prints `◆ built` | S2 |
| 40 | test chained with `;` before commit | S6 break-check entry ("`&&`, never `;`") |
| 41 | kit.css `ValueParser.convert` pct == 0 | code src/kit/css/values.byn:255 `Quant.pctOnly` (already; `folded` was renamed) |
| 42 | struct field with a default may be omitted | S1 declarations entry |
| 43 | cache invalidated by several events needs a test per event | S6 break-check entry |
| 44 | 0.4.4 has no clock or bench; bench recipe; `--emit-c` | "no clock" dropped, obsolete (`HandlerBudget.cpuNow()`); bench-by-copy recipe dropped with it; `--emit-c` → S2 |
| 45 | `work/todo.md` union resolve brings back deleted lines | S6 |
| 46 | mid-turn message and the Fable guard | Dropped (Fable guard, decision E) |
| 47 | `List<T>` has no `insert`; single test 2+ min | S1 missing-stdlib; timing superseded by S2 (~3.5 min) |
| 48 | library module has no mutable state; `Atomic` at module level | S1 no-globals |
| 49 | cannot assert a panic; `tools/panics/`; signal-killed status | S2 panics entry; status capture is in scripts/check-panics.sh:29 |
| 50 | count cost through a private `ref i64` | S1 no-globals |
| 51 | `BidiLine` private lists → sibling test | Dropped: duplicate of AGENTS.md (sibling tests for private names) |
| 52 | `--emit-c`: empty `list.copy()` no heap call; `for x in s.field` aliases | S2 build entry (heap fact); aliasing detail dropped as a perf note, not a trap |
| 53 | no re-exports; generator import lines | S1 re-exports |
| 54 | no `Atomic`, `Mutex` or `Cell` | Dropped, obsolete (Atomic exists); `ref this` counting → S1 no-globals |
| 55 | bench whose damage misses the window | S2 bench entry |
| 56 | `in` keyword; `into`; const struct literal; `split`; `shaped`; demo `package.byn` | S1 keywords, labels, const, missing, BYN5001; demo `package.byn` dropped, obsolete (every demo has one) |
| 57 | 0.5.1 `Io.stdin.read`; `idAt(attachNew(…))` BYN3004 | S1 effects (`uses suspend` chain) and BYN3004 entry; `stdin.read` signature dropped (stdlib API, not a trap) |
| 58 | land compiler: particles, `public const`, field/method, `throw`, unique List, `@cLayout` | S1 (labels, const, overloads, unique, FFI) |
| 59 | posted NSEvent point off while window zooms | code src/kit/platform/macos/appkit.byn:864 (already) |
| 60 | `with`/`in` keywords; bool named; field shadows module | S1 keywords, bool, shadowing |
| 61 | key NSEvent keeps one UTF-16 unit; post via CGEvent | code appkit.byn:1807 (already) |
| 62 | `context` keyword; raw dead keys compose; `discardMarkedText` | S1 keywords; code appkit.byn:2079 (already) |
| 63 | regular-policy app took user's typing; policy prohibited | code appkit.byn:816 (already) |
| 64 | no enum statics; no `comptime if`; `switch =>`; `byte` | S1; "`comptime if` not built" dropped, obsolete |
| 65 | `worker.js land` with `out/`; grammar conflicts; report-text criteria | Dropped (worker.js, decision E); grammar merge → S6 |
| 66 | check worker claims; Swift NSTextView probe | S6 worker claims; S3 Swift probe |
| 68 | `--owns` one glob per flag | Dropped (worker.js) |
| 69 | zsh `$O` not word-split | Dropped (worker.js) |
| 70 | prompt naming `~/.claude/tools` refused as control plane | Dropped (worker.js) |
| 71 | function type cannot carry `uses`; owner said not now | S1 effects; board status dropped |
| 72 | 0.5.3 `public const`, public free functions, no overloads, particles | S1 |
| 73 | scripts need `BAYAN=`; don't touch `~/.local/bin/bayan` | S2 verify entry |
| 74 | `worker.js land` refuses with `out/`; "can't commit" | Dropped (worker.js) |
| 75 | two workers adding grammar conflict on land | Dropped (worker.js); grammar union → S6 |
| 76 | PLAN-CHANGE gate | Dropped (worker.js) |
| 77 | Neon classes `neon-think1/2` | Dropped, obsolete (decision E) |
| 78 | kit API change breaks driver/demo: build-check | S2 verify entry |
| 79 | 100k-line Fluent probe 71.5 GB; no stress probes on mb1 | S1 strings (number kept); S6 mb1 probes |
| 80 | 0.5.3 leaks old string on reassignment | S1 strings (newer fact wins: no string release at all) |
| 81 | ui-check `wait:` breaks log check; `--write` rewrites all | S3 |
| 82 | MacHost element frames are screen points | S3 driver entry |
| 83 | spec 013 T1 probes header; build with pinned binary | S2 verify entry |
| 84 | (a) `MacHost.next` starves fibers | Fixed in code: src/kit/ui/run/loop.byn:81 (yields around `nextEvent`), waker.byn:1; rule "only a posted event shortens the wait" → S4 |
| 85 | (b) compute result on `ch.sender.share()` | S2 `Io.Simulated` entry |
| 86 | (c) `postEvent:atStart:` from a compute thread wakes main (6 ms, 9.7 ms) | S4 |
| 87 | (d) lambda may capture; stored closure BYN3223; `dyn` BYN1004 | S1 lambdas, function values |
| 88 | spec 013 0.5.3 facts header | n/a (header) |
| 89 | no `tryReceive`; Arc(Atomic) count | S1 missing-stdlib |
| 90 | function field not sendable (BYN6017) | S1 function values |
| 91 | function type `uses` enforced only for suspend | S1 effects |
| 92 | `comptime if` not built | Dropped, obsolete (273 uses on 0.5.7) |
| 93 | `Fiber.yieldNow` / `Fiber.sleep` under test | S2 fibers |
| 94 | executor holding its own sender; qualified calls; `with`/`out` | S2 parked-fiber entry; S1 qualified calls, keywords |
| 95 | failing assert in a scope hangs | Dropped, obsolete (0.5.5+: fails, does not hang; see S2) |
| 96 | 0.5.3 cancelled job in `shield` | Section 2 (kept per Neon review; marked "seen on 0.5.3") |
| 97 | headless tests passed, real window broken; `window > .column`; `min-block-size: 0` | S3 headless entry; S5 page entry |
| 98 | zdiff3 merges (corrupted) + pin move 0.5.3→0.5.5 | S6 zdiff3 (lost text restored from fed8de61); pin move → S2 `bayan format` entry |
| 99 | thread CPU clock, load 30–70 | S2 timing entry |
| 100 | `bayan test` proves nothing about native pixels; bisect by md5 | S3 headless and transcript entries |
| 101 | ui-check fails with scaled coordinates while display sleeps | S3 display-asleep entry |
| 102 | fake-host Return is `text:0a` | S2 fake-host entry |
| 103 | bool query `hasQueued`; `Platform.pending` field | S1 BYN5002 entry; field/method clash in S1 overloads entry |
| 104 | `runModal` panel can't be driven while display sleeps | S3 |
| 106 | a test can drive a Lawh app live (0.5.5) | Shipped as `UiTest.live` (design doc 013-ui-test-api-review); tuple move → S1 |
| 111 | labels are particles only, spec says more | S1 bool/labels entry ("trust the pinned compiler") |
| 113 | `(ref p) => …` lambdas | S1 lambdas |
| 116 | cloud session has no `~/.claude/tools` | Dropped (cloud session, decision E) |
| 117 | Linux link failure; `comptime if` per-OS rules; linux-check | S1 per-OS entries; S2 verify entry |
| 118 | split `Channel.open` with `switch move`; Sender null leaks; parked fiber fails | S1 tuples; S2 parked-fiber entry |
| 119 | span-return borrow; unique List/Arc; bool label; `case .a(let _) or .b` | S1 |
| 120 | driven window runs one scripted event at a time (sentinel) | code appkit.byn:345 `scriptMark`, :1839 `follow` (already) |
| 121 | mouse coalescing merges posted scrolls | code appkit.byn:796 (already) |
| 122 | driven window ends only when last frame shown; `keepFrame` | S5 keepFrame; code platform.byn:400 (already) |
| 123 | Midad scratch copy vs dirty worktree | S6 |
| 124 | `CFStringCreateWithBytes` drops one U+FEFF; `nativeStringOf` | S4 BOM entry; code appkit.byn:3300 (already) |
| 125 | `fails` twin; keywords; `List<u8> ==`; `--only` 2 min | S2 panics; S1 keywords, missing; timing superseded (S2) |
| 126 | `resize:` waits for its sentinel; `sizeSettled`, `holdsSize` | code src/kit/platform/keys.byn:390 (already) |
| 127 | no `BAYAN_CC`; zig cc; Linux host memory | code (new) scripts/linux-check.sh:8 |
| 128 | "no line from the app in ~4500 ms" = display asleep | S3 display-asleep entry |
| 129 | fibers share one thread (`appHung`); capacity-1 send parks | S2 fibers and parked-fiber entries; `appHung` is implemented |
| 130 | lambda reading a List `let` BYN2780; `demos` symlink | S1 lambdas; S2 symlink entry |
| 131 | lambda can't capture `var`; `fails` lambda type; `catch switch` assign; `@nightly`/`@cases`; `.copy()` element | S1, S2 |
| 132 | native gates need awake screen; `caffeinate -dimsu` | S3 display-asleep entry |
| 133 | leak hunt: `using let arena`; `f(g())`; `List<string>` elements | S1 leaks entries; S3 leaks entry |
| 134 | emitted C has no string release; leaks tooling; perf-check | S1 strings; S3 leaks |
| 135 | `Catalogs.addCompiled` matches no tag; pseudo-locale; fuzz seed | code src/kit/locale/catalog.byn:391 (already: release-only); seed → S5; pseudo-locale note dropped (status) |
| 136 | CoreText NULL past 10,240 units | S4 CoreText entry (merged) |
| 137 | `CFStringCreateWithBytes` drops U+FEFF; UTF-16 | S4 BOM entry (merged) |
| 138 | porting pre-0.5.5 branch: `bayan format --input-forms` | S2 `bayan format` entry |
| 139 | live resize loop; `grab`/`follow`; zones 3 pt, 10–12 pt | S4 |
| 140 | driver input is real; edge presses resize; driver `resize` drops idles | S3 driver entry; idle-drop is in the driver code |
| 141 | CoreText NULL past ~10,000 units; `shapeChunk` | S4 CoreText entry (merged); code appkit.byn:294 (already) |
| 142 | run screen commands through `with-screen.sh` | S3 |
| 143 | live resize undrawn strips; CATransaction; recording | code appkit.byn:2195 (already); recording tools → S3 |
| 144 | profile with `sample`; damage-only redraw | S3 profile entry |
| 145 | `LAWH_DAMAGE_CHECK=1` | S3 |
| 146 | `keyDown:` calls `SLSObscureCursor`; profile before guessing | code appkit.byn:2054, :3160 (already); 4 of 1,423 samples → S3 |
| 147 | look-check tab walk fails at step 1 | Dropped, obsolete (`axprobe tabs` waits for `AXFrontmost`) |
| 148 | screen-timing editors with blinking carets | S3 |
| 149 | switching input source from a terminal tool | code scripts/research/editor-bench/imeprobe-app.sh:2 (already) + (new) :5 |
| 150 | select input source from an LSUIElement app | same as 149 |
| 151 | screen runs take the owner's mouse and keyboard | AGENTS.md "Owner preferences" |
| 152 | only `tests/*.test.byn` compile; shared data in testkit | Dropped: duplicate of AGENTS.md table and docs/conventions.md "Test layout" |
| 153 | no generic methods; public generic free function BYN2001 | S1 |
| 154 | `(ref b) =>`; `Symbol.intern`; `control.uiFrame`; `where`; BYN2814; `unless`; Space/Return | S1, S2 |
| 155 | no rival benchmarks until same features | Dropped: already AGENTS.md Rules |
| 156 | particles; `context`/`out`; no `insert`; BYN3005; ICU from libicucore; Arc to compute | S1; ICU → S4; "big lanes in one arena" example dropped |
| 157 | headless transcript can match while layout wrong; `cmp` PNGs | S3 transcript entry |
| 158 | particles; one unlabeled; `out`; `move s.field` | S1 |
| 159 | never switch branches in main checkout while workers run | S6 |
| 160 | `bayan test` hides passing test's `print` | S2 |
| 161 | watching mode off-screen limits | S3 off-screen entry; code src/kit/platform/macos/offscreen.byn:1 (already) |
| 162 | nested field `ref` to `dyn ref` BYN3004; span to `dyn` shaper must outlive; `in`/`model` | S1 |
| 163 | `long`, `checked`; `rows[r]` BYN2780; `--only` matches names | S1; S2 |
| 164 | no `ref` fields; detach/attach; list via `dyn ref` BYN3002 | S1 |
| 165 | unions with payloads work; no overloads; `Task` alias; compare PNGs each step | S1; S3; "unions work" dropped (not a trap) |
| 166 | decision 010/012 bidi arrows; `.logical` in tests | S5 arrows entry; slot details in decisions 010/012 and `CaretStops` docs |
| 167 | decision 010 amended; reference engine bugs; Playwright hang | S5 reference-engine entry; Firefox pref detail in decision 010 |
| 168 | string from `ref this` interface method borrows the conformer | S1 |
| 169 | owner: checks off the visible area | AGENTS.md "Owner preferences" |
| 170 | owner: open things in the foreground | AGENTS.md "Owner preferences" |
| 171 | owner permissions: release; ghosthive, Windows box | AGENTS.md "Owner preferences" |
| 172 | `extern c` C types; data symbol `c_void*` | S1 FFI |
| 173 | blank `print` on failing test; W2 digits | S2 print entry; S5 arrows entry (W2) |
| 174 | `public const` BYN1001; BYN1067 pointer out of extern | S1 const, FFI |
| 175 | `t.0`; `TaskDone.value.take()` BYN2788; `@cName` aliases | S1 tuples, unique, FFI |
| 176 | adding an `EventKind` case breaks budget.byn switches | code (new) src/kit/platform/platform.byn:25 |
| 177 | ObjC method as `@exportC` + `class_addMethod`; nil params; `context`; `c_ulong` | S4 ObjC entry; S1 keywords, FFI |
| 178 | run ui-check through `with-screen.sh --watching`; deliberate golden change | S3 screen and transcript entries |
| 179 | `performKeyEquivalent:` on disabled items; ``` fences compile | code src/kit/platform/macos/menu.byn:6, src/kit/platform/menu.byn:63 (already); fences → S1 |
| 180 | grid scroll bars placed by kit; reorder slot from dragged start | S5 grid entry; code grid-header.byn:136 `uiGridSlot` (already) |
| 181 | `FakeTextShaper` leaves no glyph runs | S2 fake-host entry |
| 182 | `--only` compiles whole package; parallel mutations | S2 |
| 183 | background job dies with tool call; grid probe nodes (23) | S2 nohup entry; S5 grid entry (count lives in the test) |
| 184 | grid scroll room +2 points; `unless` BYN1022 | code grid.byn:1196 (already) + (new) :1199; S1 discard entry |
| 185 | `in` keyword; extern bool BYN2304; `NSSharingServicePicker` loop; `pbs` NSUUID | S1; S4 picker; `pbs` in code src/kit/platform/macos/files.byn:236 (already) |
| 186 | `bayan check` does nothing; kit.io not on Windows; per-OS stubs BYN2902 | S2; S5; S1 |
| 187 | label placed by own paragraph direction; fake raster draws no pictures | S5; raster part dropped, obsolete (V2b composites images) |
| 188 | perf-check leaks per event; `position: relative` reorders transcripts | S3 leaks; S1 strings; S5 |
| 189 | fake host culls glyphs coarsely; nowrap; `overflow: hidden` padding box | code (new) src/kit/ui/testkit/ui.byn:19; S5 overflow entry |
| 190 | `PlatformAxNode`/`AxCaps` by value; grid AX keys; tooltip only when AX on | code (new) src/kit/platform/ax.byn:9, (new) src/kit/ui/control/grid-access.byn:19; tooltip in grid-window.byn:585, grid.byn:59 (already) |
| 191 | `Io.run` BYN6004 with `[.fs]`; `Io.Evented`; `out`/`fails`; generic method | S1 capabilities, keywords, generics; S2 `Io.Simulated` |
| 192 | module-level value needs `()`; type-first params; `setRuns`; `setRects` damage | S1; S5 |
| 194 | stylesheet call: import cycle; qualified literal; unique; borrows; particles; scratch probe | S1; S2 fast-probe entry |
| 195 | `local/lawh` is a library: verify with `"$B" test` | S2 verify entry |
| 196 | icon rows vs model rows | code (new) src/kit/ui/control/grid-geometry.byn:341 |
| 197 | group text per-row run; `uiGridGeometryCopy` | code (new) grid-window.byn:364, (new) grid.byn:1280 |
| 198 | V3 design: no capped scan or estimate | code (new) grid-geometry.byn:81 |
| 199 | fake image calls composite; refresh UI and Look goldens; laws-check verdict | S2 goldens; S6 worker claims/laws-check; image transcript format is in the testkit code |
| 200 | owner: delegate to Claude workers; never kill running work | AGENTS.md "Owner preferences" |
| 201 | `List<GridColumn>.copy()` BYN2784; nested receiver BYN3005 | S1 |

Header intro ("append a terse line when you learn a gotcha") → new header, reworded with the file's rules.
