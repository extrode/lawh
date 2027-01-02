# Todo — Lawh

The unscheduled backlog: everything known to be worth doing that nobody has committed to a date.
Items enter here from anywhere (a review comment, an out-of-scope note, a bug found in passing)
and leave by being promoted into `status/next.md` or dropped with a reason.

Keep it honest rather than tidy. A backlog that only contains things someone intends to do is a
wish list; the value is in recording the ones nobody has got to yet.

## Now-ish

- 2027-01-02 Revisit Decision 024 D6 (`docs/decisions/2027-01-01-024-windows-window-choices.md` — no menu bar when
  content is under the title bar; Alt/F10 opens menus as one popup) once a sample app runs on Windows (owner asked to
  be reminded before locking it in).
- 2027-01-02 Windows UI coverage follow-ups (non-blocking for v0.7.0): `uia-tree.ps1` returned `0 windows match, want 1`
  on `wlt1`; `spike-shell` timed out at 120s during live on-screen Windows UI run.


- 2026-12-10 remove Swift host when bayan FFI emits calls (coordination board: lawh → bayan FFI). When bayan posts
  that FFI with items (1)–(6) is on its dev, this is Lawh's next task, before new features: `kit.platform` calls
  CoreText/AppKit itself per `docs/architecture/001-platform-boundary.md`, `demo/bidi-caret/macos/` goes.

Small, clear, and could be picked up without a design decision.

- 2026-12-30 `lawh-mcp`: thin MCP stdio bridge over `lawh-driver` (right after 0.6.0, ~1–2 days). Finish `snap.inline`
  (PNG → base64) in `driver/main.byn`/`client.byn`, default `LAWH_OFFSCREEN=1` + screen-lock guard, expose `launch`,
  `tree`, `act`, `snap`, `resize`, `locale`, `menu`, `close`, live `ax_audit` (`AxRules` over driver from 023 T14),
  and `contrast_check` (`scripts/contrast-check.mjs`). Complements `bayan-mcp` for live UI debugging of Lawh/Dalil/Midad.

- 2026-12-27 macOS `blurRect` buffers (`blurOne`/`blurTwo`, `appkit.byn`) only grow: after one large backdrop two
  buffers of its pixel size stay. Drop them when the surfaces rest (mind the idle loop blocking first).
- 2026-12-27 a wrapped `textView(as: .area)` (and maybe `textArea`) judges overflow at the width beside its bar: text
  that fits only at full width keeps the bar, or not, by history (ask L25; `uiTextBars` in `textview-scroll.byn`).
  Decide overflow at full width when wrapping; test five rows of exactly 10 cells in a 10 by 5 window.
- 2026-12-26 platform-bug sweep (`~/research/2026-12-26-lawh-platform-bugs/README.md`), check our code: a window
  closed with IME marked text still live (winit #4626 aborts); timers during menu tracking and under App Nap; saves
  need `F_FULLFSYNC` to survive power loss (snippet only; also Midad). Read its §B before the Windows spec.
- 2026-12-26 lines over 64 KB (older than 0.4.1): with wrap on, `revealRow` (`textview-cache.byn`) scrolls to the
  first row of the caret's 8 KB chunk, not the caret's row; with `.detect`, an edit to the first strong letter
  keeps the old direction until the line is laid again (seen in code, untested).

- LOW (review 2026-12-10, fbdb4c5..15f3f84): the host drops Option, so ⌥←/⌥⌫ arrive as plain `left`/`backspace`;
  word moves need `alt-` names in the key set (`demo/bidi-caret/macos/main.swift` keyDown, contract 001).
- Replace kit.ui.node's `u32` state word with `Set<StateFlag>` when Bayān ships `Set<T>` (not in 0.4.4).
- Rename `StateFlag.ticked` to `checked` if Bayān ever makes `checked` contextual; it is a reserved keyword in 0.4.4.
- kit.ui.node `Table.make(tag:)` defaults to 0, so two untagged tables still accept each other's ids; the window host
  must hand each window a distinct tag, or `make` counts them itself once Bayān allows a module `Atomic<u32>` (BYN2015 in 0.4.4).
- Call `scripts/check-unicode-tables.sh` from CI once the tables are in (spec 002 R7 fresh-run, R8 imports)
- MEDIUM (review 2026-12-10, 43e3f68..3aa24a2; fix in the thin-host rewrite, not the old host): in
  `demo/bidi-caret/macos/main.swift` (1) `--snapshot --keys` keeps only the last key's error, so a bad key passes;
  (2) stdout then stderr read on the main thread with no timeout: deadlock past ~64 KB stderr, frozen window on a
  hung program; (4) `parseFrame` does not bound run/cluster offsets or the slot, so one bad line traps, and it
  rejects an empty text; (5) a ligature spanning two clusters gives the second a zero-width edge on the wrong side.
- Spec 003 R7 cost: owner amended R7 2026-12-10 (over 64 raw rects collapse to their bounding rect); built as 003 T24.
- Spec 005 plan (Neon, 2026-12-10): a theme change invalidates the root once, not 20,000 leaf rectangles.
- Runtime `Ui.addStylesheet(css text)` needs `kit.css` importable from `kit.ui` without a cycle (app stylesheet call, gap from styled label runs work).
- 2026-12-11 (007 T6) `MacHost.roleOf` is lossy where `MacRole.of` maps several roles to one AX role: AXGroup reads back as `generic` (also from `listItem`, `tabPanel`, `statusBar`) and AXRow as `treeItem` (also from `row`); a locator by those roles needs the subrole or the test id.
- 2026-12-14 (review 013 B4) compute jobs cannot see cancellation: `ITaskWork.run` gets no cancel flag, so a cancelled `.replace` job runs to completion on the pool.
- 2026-12-14 (review 013 B5) dropping a `Task` without `stop()` leaves `serve`/`serveCompute` waiting forever: the server holds both ends of the jobs channel.
- 2026-12-14 (review 013 A6) `io.save` keeps the permission bits only: owner, group, xattrs and ACLs are not carried over.
- 2026-12-14 (review 013 A7) a base name over 247 bytes always fails `create` (the temp name adds 8); temps `.name.XXXXXX` orphaned by a crash are never cleaned.

### macOS look matrix

Fixed: the ordinary field's 3-point focus ring now stays concentric at scroll and window edges. The owner's dated report below is kept as a record. The items here are still open.

- The first Lawh push button at the scroll edge loses the outer focus stroke on the top and left, even though its bezel fits. Compare scroll-edge geometry to the field's concentric fallback.
- The first segment's outer focus stroke also clips on the top and left at the scroll edge; check the group clip independently of the accent choice.
- The AppKit grouped-grid fixture clips the first row of its second group and hides its last row; size the viewport against the full native table geometry.
- The native segmented control does not highlight the unselected segment in the static pressed probe; use AppKit tracking for that pressed reference.
- The Lawh switch is smaller than the AppKit switch in the matrix. Match the native control size before comparing the track and thumb.
- The AppKit switch focus sample shows no ring; obtain the native keyboard-focus mask before comparing it with Lawh.
- The AppKit switch press sample does not highlight; capture native tracking before comparing the pressed colors.
- The AppKit switch shows a neutral checked track in the unordered bitmap; verify the active tint.
- The Lawh time field has no visible stepper, while the native time twin has one; match picker affordances before comparing geometry.
- The native slider focus sample shows no ring around its thumb; capture the keyboard-focus mask separately from the track.
- The Lawh disclosure rings its label and chevron, while the native disclosure rings the chevron alone; choose the intended focus target.
- The native calendar remains US-formatted in the Arabic probe; use a native reference with matched locale and date formatting.
- The native list draws item labels at the left in the Arabic probe; match RTL alignment before measuring row positions.
- The mixed Arabic and Latin label wraps differently in AppKit. Match the available text width and set the native label's alignment before judging wrapping.

- AppKit popup and combo-box menus have no off-screen open reference yet; they need a native tracking loop.
- AppKit tooltips have no off-screen open reference yet; they need native tracking.
- AppKit dialogs have no off-screen open reference yet; the probe never orders a panel.
- AppKit sheets have no off-screen open reference yet; the probe never orders a window.
- AppKit popovers have no off-screen open reference yet; the probe never shows a window.
- macOS look matrix: the AppKit bitmap field editor clips the leading edge of its focus ring; use a native focus-mask reference independent of field-editor compositing.
- macOS look matrix: cover native hover and controls whose pressed state is only available during AppKit's native tracking loop.
- macOS look matrix: compare the disabled document tab bar with a semantically equivalent disabled AppKit reference.
- macOS look matrix: compare the disabled grouped grid with a semantically equivalent disabled AppKit table; disabling an NSControl descendant does not disable the container.
- macOS look matrix: NSTabView tab strips for pane and document tabs render black in the unordered bitmap; get a native tab-strip capture before comparing parity.
- macOS look matrix: the native NSScroller thumb does not draw in an unordered bitmap, even in legacy style; get a native visual reference.
- macOS look matrix: compare selected radio and segmented-control accent fills using a verified active native capture; the unordered native image shows neutral selected fills.
- The native progress fill is neutral in the unordered bitmap; compare its tint and track with the active AppKit progress bar.
- The native slider track is neutral and its knob uses a shadow where Lawh uses a stroke; compare equal-length tracks with an active AppKit slider.
- The native disabled slider knob jumps to the leading corner in the unordered bitmap while the track still shows 50%; obtain a valid disabled reference.
- macOS look matrix: spinner versus three-dot progress uses different artwork; decide whether the macOS look should use the AppKit spinner.
- macOS look matrix: level indicator height and square ends differ from AppKit; verify with identical widths and accent thresholds.
- macOS look matrix: match grouped-grid row/icon geometry and icon-grid tile fixtures before measuring bitmap parity.
- macOS look matrix: Lawh's search field has squarer corners than NSSearchField; check the current native control variants and their focus masks before changing the shared look.
- The native RTL search glyph stays on the left while the placeholder moves right; verify AppKit's live RTL layout and use the same placeholder in both fixtures.
- Lawh dims both the disabled search glyph and placeholder; the native fixture dims the glyph but its placeholder remains darker. Compare matched placeholder strings before tuning contrast.
- macOS look matrix: Lawh's multiline area rounds its edge while the AppKit scroll-view fixture is square; compare against the equivalent text view bezel.
- The native multiline focus mask does not appear in the off-screen scroll-view fixture; capture it from the text view itself.
- The native multiline disabled sample still shows enabled text; compare against an AppKit text view with editing and selection disabled.
- macOS look matrix: a disabled virtual list has no visible dimming in either fixture; verify what disabling the list should communicate.
- macOS look matrix: the disabled icon-grid view has no visible change; compare to an AppKit collection with selection and editing disabled.
- macOS look matrix: several AppKit controls (checkbox/radio, disclosure, pull-down, segments, slider and split) still show LTR contents in the Arabic probe; verify native mirroring before treating those differences as Lawh defects.
- The radio group's pressed sample needs a native tracking reference; compare changing an unselected radio before mouse-up.
- The disclosure's pressed sample needs a native tracking reference; the static highlighted cell is not equivalent.
- macOS look matrix: AppKit's checkbox glyph stays on the left in the off-screen Arabic probe even though the Lawh RTL glyph is on the right; verify the native control's actual RTL appearance.
- macOS look matrix: macOS date field uses a calendar popup in Lawh but AppKit's gallery twin uses a stepper; compare each against a native picker with the same affordance.
- macOS look matrix: AppKit's off-screen bitmap does not show the active accent on the checked checkbox; confirm the key-window reference without interacting with the owner's desktop.
- The Lawh RTL checkbox focus ring is visibly off-center around the glyph; compare the `ring-area` and glyph centers.
- The Lawh RTL radio focus ring is four device pixels left of the glyph center at 2×; compare the `ring-area` and circle widths and origins.
- macOS look matrix: the pull-down trigger's steady pressed sample is unchanged in Lawh, but AppKit highlights its cell; compare equivalent mouse-tracking transitions before changing the trigger.
- The Lawh pull-down chevron is heavier and taller than the native chevron at the same control height.
- macOS look matrix: match split pane heights before comparing divider geometry.
- The native split focus fixture rings a pane instead of its divider; capture the actual native keyboard-focus affordance.
- The focused Lawh split divider stays blue when the window goes inactive; the native fixture suppresses its focus highlight.
- The slider's static pressed sample is unchanged in both renderers; compare a thumb drag with the pointer held.
- The split's pressed sample is unchanged in Lawh and unavailable in AppKit; compare the divider during an actual drag.
- The split's disabled sample is unchanged in both renderers; check that a disabled split prevents moving the divider without dimming its panes.
- The unordered AppKit list does not show selection changes; obtain an active selected-row reference.
- The unordered AppKit grouped table does not show selection changes; obtain an active selected-group-row reference.
- The unordered AppKit icon collection shows no selection change; obtain an active collection selection reference.
- The unordered AppKit icon collection shows no keyboard-focus change; verify the focus target and mask.

## Later

- 2026-12-25 `TextPaint.damage` compares rects only, as the grid's did before `06641113`; fix it before a control uses it.

Real, but needs a decision, a dependency, or more information first. Say which.

- 2026-12-22 (from Dalil's focus-out ask) A held divider, header move, scroll bar, split or field/list drag still survives `focus` "out"; only a grid's armed press and sweep end (`uiGridPressCancel`, src/kit/ui/control/grid-drag.byn).
- 2026-12-22 (Midad 024) Shifted menu/key normalization uses US-ANSI character pairs. Exact shifted punctuation on
  non-US layouts needs translation by hardware key code through the active layout, not this pure reverse table.

- Style resolution (spec 005) must mark children when an inherited value changes; the node table's walk only
  clears marks and does not guess (needs spec 005).
- Node names are stored as the caller's string; confirm the ownership rule for borrowed strings before markup
  lowering (phase 3) builds tables from parsed text (needs Bayān memory-model answer).
- Map kit.ui.node roles to ARIA, or widen the closed list of 30 (needs the owner, spec 001 open question).
- Bayān 0.4.4 enforces a particle on every labelled required parameter (BYN5006), though spec §10 (Q1312) lets a
  parameter use its own name; APIs are shaped around particles until the compiler follows the spec (Bayān gap).
- Bayān gap: no tuple destructuring in `let` (`let (a, b) = f()`); `kit.ui.text` `decodeAt` packs two values into an i64 instead. Revisit when Bayān has it.
- kit.ui.text `graphemes(text)` as a `for`-able, allocation-free view (spec 002). Needs Bayān: a struct cannot hold a borrowed `ReadOnlySpan<u8>` in 0.4.4 (BYN3001); `graphemeEnd(text, from:)` stands in
- Bayān gap: 0.4.4 rejects a non-particle label on a required parameter (BYN5008/BYN5006, e.g. `missing bool missing`), though spec §10 (revised 2026-12-04) says the label is "otherwise its own name"; kit.ui.text works around it with particles and small structs
- Bayān 0.4.4 gap: a public free function added to `kit.ui.text` (`caretStops`, even a one-line `caretProbe(i64 x)` in bidi.byn) is BYN2001 "not defined" from `tests/`, while `graphemeEnd` resolves; caret stops are a static `CaretLayout.stops(text, for:)` instead. Find the rule and file it upstream.
- Demo: `bayan run`/`build demo/bidi-caret/main.byn` prints 8 BYN5014 warnings (stderr) for words in bidi.byn that the root `package.byn` grammar already lists; the root grammar does not reach a script outside the package. Harmless; a demo `package.byn` might silence it.
- 013 T17a out of scope: a single 1 MB line (horizontal virtualization); kit.ui.edit lays out a whole line at a time.
- 013 T17a out of scope: piece-table content for `TextField`, only if T14 shows the per-keystroke content copy matters.
- torture gap: not planned (spec 008 B103, B116, B177): dictionary line breaking for Thai, Lao and Khmer, kashida justification, tab stops. No spec or plan yet; each needs a design call first.
- torture gap: CSS text properties not in the style compiler (spec 008 B127 hanging-punctuation, B128 line-break, B131 word-break keep-all, B134 CJK justification, B151/B152 line-height below 1, B166 mark clipping under overflow, B198 letter-spacing, B199 word-spacing); each row stays a gap until its property exists.
- torture gap: not applicable (spec 008 B209, B210): WPT reftest viewport and HarfBuzz hb-shape input rows test other engines' harnesses; permanent, kept so the taxonomy stays whole.
- 2026-12-18 (008 port): spec 008 files carry Bayān 0.5.6 warnings dev had cleared elsewhere: BYN2248 (`?? ` on a non-optional, text-fuzz.byn, laws-text.test.byn), BYN3224 (string rebuilt in a loop, torture-b1-linebreak, torture-edit, laws-text tests), BYN2405 (torture-fuzz.test.byn:13), and BYN5014 grammar words.

## Dropped

Not doing, with the reason. Kept so the same idea does not get re-raised every quarter.

- LOW (review 2026-12-10): draw held chunks missing from `Renderer.render(through: order)` — dropped 2026-12-10: layout's order leaves out `display: none` subtrees on purpose and the renderer cannot tell those from "not laid out yet", so the fix (ccc `fix/render-unordered-chunk`, unmerged) painted hidden text; the pipeline always lays out before it renders.
- (nothing yet)
- LOW: the layout random-edit harness (`LayoutWorld`, tests/layout-incremental.test.byn) never takes `Layout.run`'s idle short cut after a width-only edit (the root keeps a descendant mark), so mutations there show only in the R14 resize test (found proving L009/L010, 2026-12-10)
- LOW (005 review): `tools/style/compile.byn` re-parses the loaded set once per newly found `@import` (O(N^2) parse in chain length); on-demand reads need an `fs` capability on `ISheetSource.read` in src/kit/css/parse.byn.
- Pipeline (plan 2026-12-10-002): text colour, font and size from the text group do not reach glyph runs; the caller shapes and sets runs (src/kit/ui/style/pipeline.byn).
- Pipeline (plan 2026-12-10-002): the renderer draws one uniform border, so per-side border widths collapse to the block-start side.
- LOW (perf/node-class-alloc): `Table.removeClass` keeps an emptied class pool entry on the node, since giving it back appends to `classFrees` and `removeClass` has no `uses alloc`; it is returned when the node is freed or `setClasses([])` runs.
- Move `tools/panics/` + `scripts/check-panics.sh` into `bayan test` once Bayān can assert a panic in a test; neither runs in CI yet.
- First window (plan 2026-12-10-003): `kit.ui.present` has a rounded-rect fill (011 T10) but draws a rounded box that its clip cuts square, and sends a glyph, image or path whole when it meets the clip; exact output needs a clip call at the platform boundary (src/kit/ui/present/present.byn).
- 011 T10: path stroke is out of scope; `PathPrim` is fill only, and the raster, present and platform have no stroke (src/kit/ui/render/contract/list.byn).
- 011 T10: `scripts/native-check.sh` window pixel parity will differ at the window demo's rounded corners (border-radius 6px) until the Swift stand-in host is removed (P4): native draws them round, the stand-in square.
- First window: `kit.ui.shape` places the baseline at 80% of the line height and ignores `text-align`, `letter-spacing`, `font-weight` and `font-family`; the host reports no ascent and `shapeRun` takes no font (src/kit/ui/shape/shape.byn).
- First window: the demo shapes each paragraph once at a provisional 15pt before its style is known, then again at the styled size; a text node's font size could be read from a style pass before the first shaping (demo/window/main.byn).
- First window: per-frame cost grows with content: `HostPresenter.present` resends every chunk of a damaged frame (the host keeps one whole frame) and allocates per run, and `PlatformMeasurer.place` scans every glyph per visual run (src/kit/ui/present/present.byn, src/kit/ui/shape/shape.byn). Idle frames are skipped since perf/present-skip-idle.
- When spec 001 adds a role/state table (which states each role can have), restore spec 005 R4's dropped example: a selector naming a state its role can never have is an error (owner 2026-12-10; src/kit/css/selectors.byn).
- Native backend: on-screen typing (Arabic and English), arrows and ⌘Z were not driven in the window this session; only snapshots replay keys, and close and resize were checked through System Events.
- `scripts/demo-macos.sh --stdio-host` appends `-- --stdio` after the caller's arguments, so a caller who passes `-- <args>` gets a second `--` in the program's arguments.
- Native backend: `sendForRect` calls plain `objc_msgSend` for an NSRect return, right on arm64 only; x86_64 needs `objc_msgSend_stret` (src/kit/platform/appkit.byn; review of feat/p3-ffi-platform).
- Native backend: scripts/native-check.sh checks the off-screen snapshot path only; the window path (layer contents, polling, resize, close) is checked by hand (review of feat/p3-ffi-platform).
- Review 831ccac..912b41f (low, unrefuted): `--snapshot` ignores `resize` lines that come after the first frame (src/kit/platform/macos/native.byn).
- Review 831ccac..912b41f (low, unrefuted): `writeImage` repeats after the scripted events run out, printing duplicate stdout lines (src/kit/platform/macos/appkit.byn).
- Review 831ccac..912b41f (low, unrefuted): `--stdio` silently wins over `--snapshot`/`--keys` in `PlatformOptions.parse`; say so or reject the mix (src/kit/platform/options.byn).
- Review 831ccac..912b41f (low, unrefuted): NativeHost has no teardown, so each extra window or snapshot leaks its NSWindow and views (src/kit/platform/macos/appkit.byn).
- Review 831ccac..912b41f (low, unrefuted): no main menu, so Cmd-Q/Cmd-W do nothing and Dock Quit exits without a `quit` event (src/kit/platform/macos/appkit.byn); menus are 011 M2 work.
- Review 831ccac..912b41f (question for Bayan): does Bayan's `suspend` keep `main` on the process main thread? AppKit needs it.
- `src/kit/ui/testkit/ui.byn` `UiFrame.raster`: every glyph box takes the height of the frame's first shaped text (10pt when none), so headless UI goldens cannot catch a wrong font size; carry per-run sizes through `UiTest.frames` (review of feat/p5-ui-tests, 2026-12-11)
- Caret demo `CaretEditor` (src/demos/caret/caret.byn): undo keeps a full copy of the line per step with no limit; cap it if the editor outlives the demo (review 2026-12-11, feat/caret-editing)
- The emoji picker is not tried by hand in a window (press-and-hold, Kotoeri and Pinyin were, 2026-12-24).
- Input view (src/kit/platform/appkit.byn, src/demos/caret/caret.byn): `type` cuts `back` to a cluster start and may remove more bytes than the mirror assumes, and `text "" back N` from a mirror/view desync deletes text the user never deleted; resync the mirror from the editor instead (review of feat/text-input, 2026-12-11)
- `NativeHost.poll` waits 0.1s per pass, so an idle window wakes 10 times a second to read the input view; wake on the view's text-did-change notification instead once Bayān has callbacks (review of feat/text-input, 2026-12-11)
- With the window key, an input method composing takes Return/Tab: if it inserts a control character into the input view, `CaretEditor.type` drops it after the mirror already moved on; unverified with a real IME (review of feat/text-input, 2026-12-11)
- kit.ui.text Words.isWordLike counts non-ASCII punctuation (، « …) as word-like: General_Category not vendored, so double-click can select a lone mark (spec 006 T7).
- kit.ui.edit Conventions.running() always returns .mac: Bayān 0.4.4 has no compile-time OS test (comptime if target.os fails BYN1002) (spec 006 T5).
- kit.ui.edit single-line paste turns \n into spaces and cmd-backspace at line start eats the \n: TextEdit behaviour unverified, check in T14 probe.
- kit.ui.edit mac shift-click keeps the anchor; NSTextView may extend from the far end: confirm with the T14 NSTextView probe.
- kit.ui.edit paste's linear-time build (review 006 loop 2) has no test that fails on a quadratic revert; caret demo releaseDraws call site is unreachable until Conventions.running() can return gtk/windows.
- ui-check-macos.sh flaked once (2026-12-11, under load from 2 parallel workers): event diff `< event mouse down 200 80 clicks 3`, i.e. a triple click counted differently; passed 2 reruns. Click counting in driven runs may depend on wall-clock spacing; stamp click state on posted events.
- kit.driver mac.byn: `window()` and the post functions still `panic` when CoreGraphics returns null (event source, window list); fail with HostError instead (driver-fixes worker, 2026-12-11). EINTR retry path is unverified natively (could not provoke EINTR).
- Midad board 2026-12-11 (callback backend): a Bayān panic must not unwind through AppKit/CoreText frames; once IMPs run Bayān code, catch at each @exportC entry and fail the frame instead (criterion for the callback backend).
- Midad board 2026-12-11: copy `CTRunGetGlyphsPtr`/`CTRunGetPositionsPtr` data before releasing the CTRun (check src/kit/platform/appkit.byn shaping path).
- Midad board 2026-12-11: fallback fonts need a retained `CTFontRef` table behind `ShapedGlyph.font`, released with the shaper.
- Midad board 2026-12-11: `drawGlyphs` could take spans instead of per-frame lists (perf, not correctness).
- 2026-12-11 (007 T11): driver trace files carry no before/after PNGs: the server never calls `Trace.attach` (`src/kit/driver/client.byn`).
- 2026-12-11 (007 T11): `tools/driver/gen-viewer.byn` only regenerates the template (`--check`); there is no CLI that renders a saved trace JSON into a page.
- 2026-12-11 (owner report, 007 T14 scene): pointer never changes. A `Ui` now sets the shape on every mouse move and its fields set none of their own (2026-12-12, tests/control-field.test.byn), so an I-beam AppKit's hidden input view sets lasts one move. Left: the fix is not yet checked in a real window (screen locked), and demos that drive a bare `TextField` without a `Ui` still forward mouseMove to it only while pressed.
- 2026-12-11 (007 T12): a real pointer moving over a driven window makes the app log `event mouse move` lines, which fail a driver-check comparison.
- 2026-12-11 (007 T12): the app's `event` lines are print-buffered until quit, so they can interleave with driver channel lines on the same stdout.
- Neon FFI review 2026-12-11 (tmp/neon-review/ffi-review.out), spot-checked: kit.driver `MacHost.writeLine` has no SIGPIPE guard (no `signal`/`F_SETNOSIGPIPE` in mac.byn), so a child that closed stdin kills the driver instead of failing `.exited`; `poll`/`read`/`write` treat EINTR as exit.
- Neon FFI review: `MacHost.quit` calls `terminate` then `waitUntilExit` with no timeout or SIGKILL fallback (src/kit/driver/mac.byn:434); a wedged app hangs the driver.
- Neon FFI review: appkit.byn:1000-1001 reads `characters`/`charactersIgnoringModifiers` and :571 `layer` through non-nullable `send0`; NSEvent.h marks both strings `_Nullable`, so a nil traps (exit 134). Use `sendMaybe`.
- Neon FFI review (narrowed 2026-12-18): `publish` and `NativeHost.make` now drain a pool; `show` still runs with none. `OBJC_DEBUG_MISSING_POOLS=YES` on the driven gallery counts 3 objects at start and ~0.4 per event on the main thread, so it is not urgent.
- Neon FFI review: `CGEventKeyboardSetUnicodeString` (driver postText, appkit `drive`) is reported to keep at most 20 UTF-16 units per event; unverified, check with a 40-unit postText before relying on long text posts.
- Neon FFI review: `objc_msgSend` cast to `void` for selectors returning BOOL (`makeFirstResponder:`, `setString:forType:`, `setActivationPolicy:`) drops failures; `-[NSEvent type]` read as signed long.
- Neon FFI review: driver timeouts and `nativeNow` use wall-clock time (`CFAbsoluteTimeGetCurrent`, `NSDate`); a clock step skews timeouts and ticks. Use a monotonic clock.
- Neon arch review 2026-12-11 (tmp/neon-review/arch-review.out): TextField copies the whole content per edit and per undo step and rebuilds FieldLayout.uniform (src/kit/ui/edit/field.byn:570-595); fine for form fields, not a base for Midad's buffer.
- Neon arch review: `Renderer.render` -> `table.service()` zeroes every mark (src/kit/ui/node/node.byn:591/739/864); calling render before Styler.run/Layout.run drops pending work silently. A WindowTree facade enforcing style -> layout -> place -> render was suggested.
- Neon arch review: `MacRole` (AX role strings) lives in kit.ui.node/ax.byn, a macOS detail in the cross-platform node table.
- 2026-12-12 (011 T7): a right-to-left field row's line start uses the shaped line width, which ignores trailing spaces, so a caret after trailing spaces in an RTL field sits at the row's edge (`Ui.placeFields`, `src/kit/ui/control/ui.byn`).
- 2026-12-12 (011 T7): window focus events (`focus in`/`out`) are not passed to text fields, so a field's selection stays `accent-subtle` and its caret keeps blinking while the window is in the background (`Ui.route`). (ui-auto B: `Ui.route` now passes them to the focused field, and the caret and ring hide; the selection colour is unchecked.)
- 2026-12-11 spec 011 gap: IME composition is not forwarded, so R5/LC2 "list updates keep the open IME composition" is untestable; needs its own spec (owner: build 011 now, gap later).
- 2026-12-11 spec 011 gap: styled motion (`transition`, `animation`) and elevation (`box-shadow`) are `notSupportedYet` (`properties.byn:179-222`); controls change state instantly until a style-motion spec lands.
- 2026-12-11 Bayān v0.5.1 never frees heap storage (evidence `tmp/009-rss.out`); fix on Bayān `feat/list-drop`. Keep long runs and generators bounded until the pin moves.
- 2026-12-11 (011 T4): `Layout.hitTest` allocates per call (`paintKids` builds lists, `src/kit/ui/layout/hit.byn`), so `Ui.handle` leaks a little on every `mouseMove` under Bayān 0.5.1; needs an allocation-free hit walk.
- 2026-12-11 (011 T4): `bayan test` run from `tests/` warns BYN5014 for words already in `package.byn` grammar (`press`, `hit`, `focus`), so the grammar seems not read for test runs.
- 2026-12-12 (011 T7): field/area pointer placement uses `TextField`'s uniform 10 pt per cluster, not glyph widths; the blink `tick` and window `focus` events are not forwarded to fields; `ui.setText` on a field drops undo history; `scripts/driver-field-*` `--ui-script` key names (`return`, `text:6869`) unverified until run on an unlocked screen.
- 2026-12-12 (011 T8 break-checks, each length-changing, run with `bayan test` (1339 tests), restored by Edit, `git diff` clean for ui.byn and scroll.byn after): wheel (`e.dy` to `e.dy * 2.0` in `wheel`) 6 failed; thumb drag (`- grab - 5.0` in `dragTo`) 2 failed; page click (`viewport * 0.5` in `pressBar`) 2 failed; keyboard (`offset + viewport + 1.0` on pagedown in `uiScrollKey`) 2 failed; app-adjusted offset (`offset = o + 1.0` in `setScrollOffset`) 4 failed; range (`high: high + 1.0` in `uiRange`) 3 failed.
- 2026-12-12 (011 T8): the renderer has no scroll translation for `ScrollOffsets`, so a scroll view shifts its `content` part with a negative margin instead (`syncScroll`); driver `Expect` has no range matcher and `mac.byn` does not read the range back; native `setAccessibilityMinValue:`/`MaxValue:` on `NSAccessibilityElement` unverified (native path unrun).
- 2026-12-12 (Bayān peer): callbacks break (d), print output lost when C calls exit(), reported fixed on bayan dev 5597999b13 (fix 4fb687bc25, unpushed, no tag); recheck the (d) repro when the pin moves past v0.5.1.
- 2026-12-12 (011 T13): free list rows stay in the AX tree while hidden (`display: none`, last place kept) because `Table` has no hidden flag; `mac.byn` does not read the place capability back and native `setAccessibilityIndex:`/`setAccessibilityRowCount:` are unverified (native path unrun); the list contract is the free `control.uiFrame(ref ui, to:, through: ref app)`, not `ui.frame(to:, through:)` (a `Ui` method passing `ref this` to `rows.bind` keeps `rows` borrowed for `ui`'s life); `scripts/driver-list-macos.sh` unrun (screen locked).
- 2026-12-12 (011 T15): no public call gives an existing node the `group` role (`Table.replace` drops the node, `Ui.add` is private, `ui.pipeline.styler` and `ui.table` cannot both be passed by `ref` in one call), so the status bar is a generic `row` named "Status"; a public `Ui` call taking a role (or `Ui.group`) would fix it.
- 011 T17: closing an overlay leaves the kit's scroll/view/split/list records for controls built inside it (prune on close).
- 011 T17: overlay layer is always LTR, so RTL apps get LTR overlay placement (flip/shift should follow the anchor's direction).
- 011 T3e: `package.byn` grammar lacks `nouns: ["accent"]` (BYN5014 warning).
- 011 T3e: `scripts/check-style.sh` does not check `tests/css-guards-sheet.test.byn` is fresh against `testdata/style/guards/app.css`.
- 011 T3e: OS settings change is polled (~0.1 s idle wake), not notified; switch to appearance/accessibility notifications once Bayān callbacks land (P8).
- 011 T3e: AppKit read of dark/contrast/reduced motion/accent not yet checked on a real window.
- 011 T3e: text size needs a px multiplier in generated `StyleProps.apply` plus a condition bit (full restyle+relayout+reshape per change); not built.
- 011 T3l: look goldens cover LTR, English, regular density only; RTL, Arabic and compact-density sheets (`testdata/golden/look/`) are left for later.
- 011 T3l: the look's closest equivalents still need kit nodes: a menu-item builder (menus use buttons) and a `group` role for the status bar (it styles `.status`).
- 011 T3k: the ring's focus colour is cached on the Ui (`ringFocus`) while the ring has `on-accent`, not re-read from the sheet.
- 011 T3l: the testkit raster paints fills, paths and glyph boxes only, so the image look goldens show no picture; borders show only where the renderer emits them as fills.
- 011 T3k: `scripts/check-look.sh --goldens` fails under the pinned Bayān 0.5.1 (`unsafe because` in src/kit/platform/appkit.byn is 0.5.2 syntax); the T3k goldens were drawn by its steps run with 0.5.2.
- 011 T3l: `look-gen.byn` is ~1000 rules (each accent-reading rule gets a variant per accent guard); `Emitter.write` now splits sheets over 64 rules into `styleSheetPart<k>` functions because one function hit the 600 s C-compiler timeout. A guard-resolved var table at run time would cut the rule count.
- VoiceOver (2026-12-12): fixed and hand-checked, every control announced on Tab. Left: the elements answer AXFocused = 0 when asked directly (src/kit/platform/ax.byn); set it on the focused element.
- 011 ui-auto A: run scripts/look-check-macos.sh with the windowed-path checks next to ui-check-macos.sh (needs an unlocked screen, Accessibility and Screen Recording permission).
- 011 ui-auto: the live drag is automated (`scripts/look-check-macos.sh --live-drag`, passing); break-checked 2026-12-12: with setContentsGravity removed it fails (captures 1 to 3 stretched: 79829, 99844, 54454 pixels over 3). Off by default because it moves the real pointer.
- 011 T7: driver/look did not answer the driver's `receives` check within 4.5 s, so driver-look-macos.sh forces its clicks; driver/field answers. Cause unknown.
- 2026-12-12 (011 ui-auto B): on window focus out a focused field keeps its `textInput:focus` border and AX `focused` (only the ring and the caret hide, Ui.windowOut); macOS drops the field's focus look in an inactive window.
- 011 ui-auto B: deleting the light `checkbox:checked::part(box)` rule line from look-gen.byn made the app panic (index out of range, src/kit/ui/style/resolver.byn:499) instead of rendering unstyled.
- 011 ui-auto B: the checkbox check compares colours against the look golden, not pixels: goldens are testkit-rastered at half scale with the box edge off the pixel grid; a 2x golden set for the native window would allow a pixel match.
- 011 ui-auto B: the window focus check drives `focus:out`/`focus:in` (a host flag); the real key-status path from AppKit into the focus event is not exercised by any automated check, because a driven window never becomes key.
- 2026-12-12 (011 T5): no group container exists in kit.ui.control, so the group tab stop (one stop, arrows inside, remembers last item) is not built; arrows move focus nowhere outside list/scroll/split.
- 2026-12-12 (011 P3 port): `scripts/native-check.sh` fails on feat/011 (window snapshot vs Swift host, 384 pixels over 40): the stdio path and Swift host have no rounded rect, so rounded cards draw square there. Fails identically before the port. Resolve with P4 (delete the Swift host and its parity check) or add `rrect` to the stdio protocol.
- 2026-12-12 (owner requirement, needs a spec): built-in localization in Lawh. No user-visible string hard-coded in kit or app code; dictionaries per BCP 47 locale with fallback (`en-GB` overrides `en`, any language with regional variants the same way); plurals, gender, numbers and dates from CLDR; authoring must be pleasant (prior art to research: Mozilla Fluent, ICU MessageFormat 2, Apple String Catalogs, gettext; not .NET .resx); pseudo-locale in UI tests.
- 2026-12-12 (owner requirement, needs a spec): the UI thread is never blocked. Long work runs off the UI thread (Bayān's concurrency primitives, to be checked, not guessed) and posts results back; a hang detector fails UI tests when a handler overruns the frame budget; written down as app guidelines so apps built on Lawh follow the same rules.
- 2026-12-12 (from spec 013 Neon critique): spec 014 Lawh app rules (responsiveness 013, localization 012, accessibility, keyboard access, right-to-left, honouring OS dark mode, reduced motion and text size), each rule with the test, law or build check that enforces it, and new-app templates that start with them in force.
- 2026-12-12 (same review): `MacHost.hitTest` converts with `f32(x)`, so a huge `at` coordinate may panic instead of answering `protocol`. `MacHost.quit` leaves `pending` lines, so `readLine` after quit returns buffered lines before `exited`.
- 2026-12-12 (Midad wishlist, later; split mouse steps done on `feat/split-mouse-steps`): momentum/phase scrolls, real key window and IME, 1x/2x backing-scale switching, menu bar swallowing ⌘Q/W/H/M.
- 2026-12-12: `scripts/ui-check-macos.sh` fails window-accent and window-close on dev (eacf02a): the frame differs from testdata/golden/native/<name>.png (488 pixels over 3, max 197, around (32,144)). Not caused by fix/driven-edge-click; find which merge moved it before rewriting the goldens.
- 2026-12-12 (Midad ask): a driven window's `event` lines go through Bayān's buffered `print`, so a run killed mid-way loses them; a driver watchdog that fails with a message was also asked for.
- 2026-12-12 (Midad FYI): a no-op `resize:` (to the current size) and a `focus:in` while focused are logged by the snapshot (`--keys`) but not by a driven window, so the two event logs differ for such scripts.
- 2026-12-12: `Native.typing`'s newline-to-Return case is no longer reached from a driven window's `text` step (fix/driven-control-text puts control text into the input view); only its test uses it.
- Driven window, rare (1 in ~300, Midad at f4b646d): `mouse-down:695x217,text:68656c6c6f20` once logged `text` before `mouse down`. Both are posted with postEvent:atStart:NO, the mouse one as an NSEvent with timestamp 0 and the text one through a CGEvent with the current timestamp; a possible cause, unchecked.
- 012 T7: `numberDecimal("en", for: ".5")` gives `.5`, CLDR gives `0.5` (formatsRound drops the leading zero).
- 020 T19: `list` as `.disjunction` on macOS comes from the tables of `FakeFormats` (English for a language they do not have): Foundation has no public formatter for "or" lists.
- 012 R12: add a measured no-allocation test for `Catalogs.shown` once Bayān has an allocation counter (the compiler's missing `uses alloc` is the proof until then, owner 2026-12-12).
- `Ui.resolveTexts` (spec 012 T13) finds each label slot by a linear scan, so a relocalize is O(text nodes squared); index it if large windows show it.
- A command whose title is changed by `commands.add` after a button/checkbox is bound shows the new title only at the next `relocalize()` (spec 012 T13).
- R7: announce a locale change to assistive technology (spec 012; not built in T13).
- Scroll bars: `placeThumb` sets a horizontal thumb's length and start but not its thickness; under the scroll tests' sheet (`ssSheet`) it is 0 points tall and cannot be clicked (pre-existing, found in spec 012 T14).
- `CatalogWatch` (src/kit/locale/watch.byn) takes no namespace, so a hot reload of a library catalog cannot pass `--space` (spec 012 T17).
- `Text.packaged` does not reject a namespace with `-`; only `loadPackage` and `--space` do (spec 012 T17).
- `readCatalog` lives in `tools/l10n/load.byn` (kit.locale has no `fs`); move it to an fs-capable helper when an app entry point needs it (spec 012 T20).
- `scripts/catalog-load-check.sh` counts `REPORT:` lines without checking they name the file; its `want()` message prints the wrong argument (spec 012 T20).
- Attach `src/kit/localizations.txt` (and each app's) to `CFBundleLocalizations` when Lawh gets an app bundler (spec 012 R14, T22).
- 012 R12: no test asserts that catalogs outside the locale chain are not loaded, and the T23 measurement does not cover it; `Catalogs.add` takes whatever the app gives it.
- 012 T24: tools/l10n/watch.byn:7 header says watch takes the same arguments as compile.byn; it has no --space or --localizations.
- 012 T18: scripts/driver-locale-macos.sh AX checks (ar titles, rtl heading, focus kept) not yet run green: the screen was locked (CGSSessionScreenIsLocked=1) on 2026-12-13, which also fails driver-look on 06328c5. Re-run unlocked, then tick T18.
- 012 review (2026-12-13): XLIFF import discards the whole file on any Fluent error (xliff.byn `read` returns text ""), and its diagnostics give Fluent-text line numbers under the `.xlf` name.
- 012 review (2026-12-13, K3): driver/locale loader fiber parses a whole file without yielding and the main loop blocks on `receive`; one file's parse stalls the UI (R7). Needs a yield inside the parse or Bayān phase-2 threads.
- 012 review (2026-12-13, C9): appkit.byn `region()` drops `@rg=` region overrides in AppleLocale; not seen on a real Mac yet.
- Q31 sweep (2026-12-13): loops that rebuild a string with `s = $"{s}..."` leak each old copy on Bayān 0.5.3: kit/driver/checks.byn:108, driver/locator.byn:99, driver/actions.byn:77, locale/catalog.byn:58, locale/formats.byn:77-78,121,282,291, platform/options.byn:169, ui/control/field.byn:114, css/selectors.byn:587, ui/style/dump.byn:76. Plain locals are freed by Bayān 0.5.5; ui/edit/field.byn:292 `killBuffer` is a field and leaks until 0.6. Fix by joining a List<string> once, or wait for the pin move.
- 012 review (2026-12-13, Neon on B2): text.byn Locale.system matches pseudo tags by string (`en-xa`, `ar-xb`), so `en-XA-US` or `en_XA` is not pseudo; parse the tag instead. Low: macOS does not produce these.
- 012 review loop 1 (2026-12-13, E3): appkit.byn idle throttle (prefs read at most once a second) has no ui-check-macos case. An OS language change cannot be scripted without changing the owner's OS preferences; the driver `locale` path (overPending, not throttled) is covered by scripts/driver-locale-macos.sh (T18).
- 012 review loop 2 (2026-12-13): catalog.byn numericKey builds `-<digits>` for every negative key or argument on each resolve (allocation on the UI thread; previously a borrowed slice). Low; only catalogs with negative variant keys.
- P5e (2026-12-13): `l10n compile --use` counts a qualified `kit.Msg.x` in an app file as an app message; the gallery hides kit calls behind `src/demos/gallery/kit-msg.byn`. Teach the scanner the module qualifier.
- P5e (2026-12-13): an ar-XB pseudo plan uses only the English source; the gallery skips the ar catalog for pseudo plans (gallery.byn `pseudo(plan)`).
- P5e (2026-12-13): gallery look: in RTL the overlay scroll bar sits on the left over the controls and covers the last button's bottom; header, scroll view and status bar have no page padding; the sample text clips instead of wrapping at 600 pt.
- ui-check-macos (2026-12-13): window-accent and window-close no longer match their goldens on dev (384 px near x=35, y=144 of window-accent); not from P5e, which leaves the window demo alone. Find the dev commit that moved it, then rewrite the goldens with --write.
- P5e review (2026-12-13, narrowed 2026-12-18): the gallery ticks only while its progress bar is on screen (`Ui.onScreen`), but still ticks while the window is not key, occluded or miniaturized with the bar in view; turn ticks off then.
- P5e review (2026-12-13): demo/gallery/main.byn's default `--locales src/demos/gallery/locales` is relative to the working directory; run from elsewhere it exits 2. Resolve it from the executable or keep requiring the repo root.
- Bayān pin (2026-12-13): L22 in v0.5.4+ makes name-first locals BYN1043 (~1,376 lines in lawh+midad). Wait for the v0.5.5 tag on the board, then `bayan format --input-forms` with it, build/test, own commit, move the pin.
- 013 T4 (`src/kit/ui/run/task.byn` computeWork/runComputeJob): if `done.send` can observe cancel after the compute side wins `claim`, neither side delivers and the task stays running; unverified whether a non-full channel send checks cancel (Neon review 2026-12-13)
- 013 T4 test T4-4 (`tests/run-task.test.byn`) passes even if the UI fiber, not the compute thread, sends the wake; only `scripts/driver-wake-macos.sh` proves the compute-thread wake
- Gallery real-window pass (2026-12-13): the kit has no `src/kit/locales/ar.ftl`, so kit strings (Undo, menu items, OK/Cancel) stay English under Arabic; the gallery's status line shows raw event names (`command`, `press`, `scroll`) in every language. Add the kit Arabic catalog and catalog messages per event kind.
- present.byn: a rounded box cut by a non-full chunk clip still takes the four-fills path (square corners); one rounded fill under `Platform.clip` would keep them (review of fix/gallery-pseudo-note, 2026-12-13).
- 013 review loop 3 (2026-12-14, ffc829e..9366e1c), left open: `task.byn:122-135` a `.replace` `start` after `stop()` cancels the running job and then returns false; `task.byn:123-126,212-223` a `.queue` `start` after `stop()` returns true and `take` later drops the input silently; `save.byn` `flush` falls back to `fsync` only on errno 45/22/25, so a network FS returning another errno for `F_FULLFSYNC` (file or directory fd) now fails the save (unverified per FS); `save.byn:233` `fallsBack` is public only for tests.
- 013 T10: UI tests that read `calls` without `UiTest.frames` (e.g. `UiTest.pointers`) don't fail on `budget` lines yet; T20 (prove L031) closes it.
- 013 T10 made `Ui.handle` and `Ui.passOn` declare `uses alloc, console` (for `Platform.report`); callers that declare only `uses alloc` (Midad) stop compiling; note it in the CHANGELOG at merge.
- 013 T11: any future native modal call (`runModal`, `popUpMenu…`, open/save panel) must bump the modal counter (`Platform.shareModal`) around it; today only the two `sendEvent:` calls in appkit.byn do, and P8 must narrow them.
- 013 T11: `driver/scope/main.byn` named in the T11 criteria does not exist; `driver/hang` copies `driver/wake`.
- 013 T12: `Ui.frame` redraws and presents on every call with a size (no "nothing changed" skip, despite its doc), so only a frame before the first `resize` writes no style/layout/paint/commit trace; T12-4 tests that case. The driver/* mains that do not use `UiLoop` write only `input` and no `handler <name>` line for the app's own handler.
- 013 T12 (Neon verify, low): a caller that runs `ui.frame` without `loop.frame`/`loop.endTurn` gets its `handler` trace line closed by the next `loop.next` and filed under the next frame (`src/kit/ui/run/loop.byn:82`).
- 013 T12 (Neon verify, low): `p.inputTraced` is set in `UiLoop.next` and cleared only in `Ui.handle`; an event the app handles without `Ui.handle` leaves it set, and the next direct `Ui.handle` drops its `input` line (`src/kit/ui/control/ui.byn:1582`).
- 013 T7 quit hold (interim, owner-accepted 2026-12-13): replace cancel-then-quit with `applicationShouldTerminate:` → `NSTerminateLater` + `replyToApplicationShouldTerminate:` once P8 gives AppKit callbacks; logout/shutdown then waits instead of reporting a cancel.
- Kit atomic save (`src/kit/io/save.byn`, 013 plan R6/R8): bind its task `critical: true` by default so close/quit hold without the app opting in (owner: standard behaviour by default).
- Idle cost (013 sluggishness debug, small in the drag sample): `NativeHost.idle` reads ~12 ObjC settings per 0.1 s wake and `CFPreferencesAppSynchronize` twice a second (`appkit.byn` idle/`languages`); poll settings at 1 s or observe them once P8 has callbacks.
- `scripts/demo-macos.sh` caret demo publishes the accessibility tree every frame (`caret.byn:69-74`) and draws every drag event uncoalesced (`caret.byn:154`): publish on change, draw once per frame.
- 013 T13: busy indicator has a leading-edge delay only; a minimum on-screen time (to stop a flash when work ends just after the delay) is out of scope. `busyShowAfterMs` is module-private: Bayān 0.5.3 has no `public const`.
- 013 T7 (Neon verify): `driver/scope/main.byn:117` calls `guard.check` only when `task.take()` returned results; an explicitly cancelled critical task returns none, so the hold would never clear there. Call `guard.check` after every take (the pattern apps copy).
- 013 T7 (Neon verify): `TaskScope.close()` (`scope.byn:71-77`) keeps `jobTaken` entries; only `held()` prunes, so a long-lived scope nobody polls grows its job list. Prune in `close()` and on register.
- 013 T7 (Neon verify): `wantCloseRequests` sets the process-wide NSApp delegate per host; a second window's host would take quit requests from the first. Revisit with multi-window (P8).
- 013 T7 (Neon verify): `CloseGuard.check` calls `showBusy(on: false)` then `closeWindow()` back to back; check the sheet's end animation does not outlive its parent window (P8 callback backend).
- 013 T16: R9's table/tree half waits on those controls; `src/kit/ui/control/` has only the list.
- 013 port (platform split, plan 2026-12-12-007): `tests/locale-catalog.test.byn:203` and `driver/wake/main.byn:17` still bind macOS-only `clock_gettime_nsec_np`; port them to `HandlerBudget.now()` so they build off macOS. `src/kit/driver/mac.byn:119` is the macOS driver and stays.
- 013 T17b: when the kit gets marked text (IME), the area pool (`Ui.syncArea`) holds the composition's row as a list holds its focused row; today no row is held.
- kit.io save (2026-12-14): the constants in `src/kit/io/save.byn` (`O_CLOEXEC` 0x1000000, `F_FULLFSYNC` 51, the errno values) are macOS-only and the module is not gated; gate or port it before a non-macOS build.
- 2026-12-17 Midad fuzz memory (5.2 GB for 200 seeds): not a Lawh regression; Lawh dev and Midad's vendored copy peak the same (5.22 GB, `BAYAN_MAX_MEMORY=16G`). Per seed `leaks` finds 11.6 MB unreachable: 10.8 MB in Midad's `fzGenerate` strings, ~0.6 MB in the fake backend's call lines (`drawGlyphs`, `platformColor`). Both are Bayān 0.5.5 leaking an interpolated string bound by `let` (repro tmp/session-1217/leak, board 2026-12-17). `Bindings.lookup` no longer builds the whole table per key (fixed, 0.73 MB/seed). Recheck when Bayān fixes it.
- 2026-12-16 P12: `Platform.alert` and `chooseFile` run app-modal (`runModal`), so the window does not redraw under them; move them to sheets (`beginSheetModalForWindow:completionHandler:`) when Bayān can make an Objective-C block, or through a delegate IMP as close.byn does.
- 2026-12-16 P12: no ui-check-macos case accepts or cancels a real open/save panel (keys posted to the pid did not reach the panel's remote view with the display asleep); add one driven through Accessibility when the owner's session is active.
- 2026-12-16 `Platform.hasQueued()` (done 2026-12-16, feat/platform-pending): whether an event is already queued, so an app drawing per event (Midad's `WindowLoop`) can draw once per batch; NativeHost would peek `nextEventMatchingMask:` with `distantPast` and `dequeue: false` plus its own `queued`/`replies`/script.
- 2026-12-18 unmerged-branch audit settled by `scripts/cleanup/branches-2026-12-18.sh` (dropped branches kept as `archive/*` tags, each message says why). Left for a re-run of that script once in dev: `feat/008-text-torture` with its `chore/worker-008-*` and `chore/worker-lawh-008-l022` (port by lead-rdfq), `chore/worker-007-t13` (merged on worker/lead-athq).
- 2026-12-17 Scroll-bar overview ruler (VS Code style: errors, search hits, changes, caret line), markers as child elements of the scroll bar so VoiceOver reads them. After M3 controls.
- 2026-12-18 014 T7: click modifiers other than shift/ctrl/alt/cmd and fractional point targets do not round-trip to `--ui-script`. (Element-target words replay through `ui.script()`, as `UiFuzzRun.replay` does since T10.)
- 2026-12-18 014 T10 (narrowed): headless gallery frames no longer leak (layout arena and `publish` temporaries fixed; 30×500 frames 1.39 GB → 20 MB). Live `UiTest.live`/`UiFuzz` sessions still grow ~0.4 GB per 20 fuzz seeds of 100 steps: every call line (`drawGlyphs` per glyph, `turnReport`'s copies, `published.copy()`) is a string in a list, and Bayān 0.5.6 never frees a string held by a dropped `List<string>`, however it was built (interpolation and `StrBuf` alike, repro tmp/temp-probe). The fuzz keeps `ticks: 2` and 50 seeds a nightly case; recheck when Bayān owns strings (0.5.7, spec 033).
- 2026-12-18 014 T8: a handler that never returns to `nextEvent` still hangs a UI test: the 013 watchdog thread only writes `hang … (stuck)` to stderr and never ends the process. Needs a watchdog that can stop the test (or Bayān thread cancel).
- 2026-12-18 native per-event leak (narrowed, perf gate `native.gallery-leaked-bytes-per-event`): what is left on Bayān 0.5.6 is strings it never frees: `nativeText` twice per key down (appkit.byn `poll`, `characters` and `charactersIgnoringModifiers`, ~32 B), a driven script's `platformFields`/`platformHexText` per line, `NativeAxSink.set`'s interpolated strings, and `PlatformOptions.parse` of a `--ui-script` (one-time, ~60 B per event of script). Recheck when Bayān owns strings (0.5.7, spec 033).
- 2026-12-18 Off-screen `--keys cmd-2`/`cmd-3 --snapshot` stays English (Arabic and pseudo): the Arabic catalog loads on a task that never finishes off-screen; `gallery-ar.png` needed a real window (`--ui-script cmd-2,wait:800`).
- 2026-12-18 `src/kit/io/save.byn:57` comment still names the private Linux host; reword to "the Linux x64 test host".
- 2026-12-18 lawh-driver `type` of text with a tab or newline posts a code-0 key the app drops (Native.typed refuses control characters), and answers ok: refuse it, or press Tab/Return. driver-check skips caret-control-text for it.
- 2026-12-11 (008 T11): `CaretLayout.stops` and `LineMeasure.measure` have no step counter, so the runs x clusters regression test only gets slow under the old code instead of failing; add a counter like `boundaryCost`. Also `LineMeasure.measure` is O(glyphs x clusters) per line (008 T9 note).
- 2026-12-11 (008 T12): Arabic harakat: `shapeRun` gives marks negative advances plus an accumulating x offset (up to 14.58 px at 36 px); `kit.ui.shape` measures by summed advances but draws at pen+offset, so lines overfill vs CoreText. Fix in `kit.ui.shape` (measure with offsets) or appkit `shapeRun` + Swift host parity. Gap B119 already has a test, so it needs its own task.
- 2026-12-11 (008 T10): `field.byn:536` `transpose` and the doc comments in `field.byn`/`layout.byn` still assume "\n"-only lines; check transpose on CR LF.
- 2026-12-11 (008 T13): `testdata/torture/gaps.txt` still lists B153–B155 (T9) and B175 (T5) as gaps though those steps landed; `scripts/check-torture.sh` owner column accepts only `T2..T13`, not `spec NNN` or a quoted todo line (R1 wording).
- 2026-12-11 (008 emergency): `separators/crlf.txt` differs from a fresh `scripts/gen-torture.sh` run (predates emergency breaks), so `gen-torture.sh --check` fails on the corpus.
- 2026-12-11 (008 emergency): CoreText caret differences on hebrew/essay, hebrew/paragraph, separators/bom, separators/nul were exposed once emergency rows stopped masking them; `coretext-deviations.txt` caret row widened to cover them, cause not investigated.
- 2026-12-18 Live resize (7edd833) replaces AppKit's own drag: Option-drag (from center), Shift (aspect), edge snapping, top-edge clamp under the menu bar and the resize cursor are not done; only bottom-right corner and right edge were compared with AppKit.

- 2026-12-18 3,103-event run after 20:35-pbvs-ab (1,589 ms, AppKit ~1,200): what is left is mostly the hidden input NSTextView's layout on each display cycle (~20% of the main thread before this change) and the kit's frame (~17%). Bitmap remaking on resize is not a cost (4 of 1,423 samples), so keeping the largest bitmap, skipping superseded sizes and clearing only the exposed area were not done. The SwiftUI twin's `scroll` line flushes AppKit's display but may not wait for SwiftUI's own update.
- 2026-12-18 The parity `scroll <µs>` metric (run 20:40-pbvs) is not valid yet: Lawh 0.017 ms, AppKit and SwiftUI 0.003 ms are too short for a drawn frame. The twins' NSScrollView scrolls after `sendEvent:` returns (responsive scrolling), so `displayIfNeeded` finds nothing dirty; Lawh's 450x400 scrolls may hit nothing scrollable (frames kept). Check that each scroll moves content (snapshot before and after), and time the twins to the next frame that differs.
- 2026-12-18 look-check failed 3× on dev after b995ede (tab walk step 1 sees `AXWindow`, not `AXButton|Cancel`) while the owner was using the machine; re-run on an idle screen. If it still fails, suspect the `resetInput` early return in `src/kit/platform/macos/appkit.byn`.
- 2026-12-18 Bayān gap (017 §3.3): a fiber parked on a child's pipe runs only when the UI thread's AppKit wait ends (0.1 s bound); 0.5.6 cannot place an I/O fiber on a second worker and `.compute` children cannot suspend. Ask Bayān (coordination.md) for I/O-worker placement or a child pipe fd the host's CFRunLoop can watch, so an LSP reader can call `MacWaker.wake()`. Not blocking: poll at ~8 ms while a request is outstanding.
- 2026-12-18 Bayān gap (017 §3.1, §3.3): strings and lists made at run time are never freed (0.5.6), so per-message LSP JSON and per-request completion lists leak; needs freeing, or Midad parses into reused buffers. Ask Bayān whether freeing is scheduled.
- 2026-12-18 Bayān gap (017 §3.2): `extern c` links prebuilt libraries only (`@link`); a package cannot compile vendored C (tree-sitter `lib.c` and each grammar's `parser.c`/`scanner.c`), so Midad needs a build script for the libs. Ask Bayān whether C sources in a package are planned. (Not verified against the compiler; the spec shows only `@link`.)
- 2026-12-18 Re-run round 2 as two tiers (017 §4): a "bare" tier with VS Code's built-in TypeScript extension disabled too (`--disable-extensions` keeps built-ins on), and Zed's server state recorded.
- TextField does not follow spec 015 R3/R4: left/right and up/down on RTL text, and left/right from an empty line (goes to the line after), differ from the text view; tests/control-textview-select.test.byn skips those cases (018 T6).
- 017 T8b: fresh text build at 1M is 117–142 ms on name_en (was 349; R44 150 ms, thin margin under load): what is left is one random arena read per row to prove equal names equal (`GridTextColumn.same`); deduping keys per distinct string (equal offsets) would skip it. Build on the pool (T9a). T8c's merges not done (`GridOrder.grow` rebuilds).
- 2026-12-19 Grid `firstScreen` misses R44 (decision 009) at 10M: numbers 23/69 ms, codes 47/107, text 53/98 against ≤33 ms, and text whose names share a 24-byte prefix misses at 1M too (48/95 ms against ≤33; at 10M, 472/914 ms). Peak memory at 10M was 4.2 GB. Likely fixes: split the pass across the compute pool (T9a), and a deeper key bound for shared prefixes. Revisit the 10M budget with the owner if the pool can't reach it. Numbers: `benchmarks/runs/2026-12-18-grid.jsonl`, run 2026-12-19.
- TextField split caret (spec 015 R3/R4) is on branch `neon/202612182108-t60z`, held: it rewrites edit-mac/gtk/windows assertions that record native behavior, and 4 caret-demo tests fail. Owner decides: spec 015 or native parity (2026-12-19).
- `TextSelections.pressStop` and `press` duplicate the press logic; fold `press` into a line/stop lookup plus `pressStop` (018 T12b follow-up).
- `UiTextView.revealNow` counts wrapped lines as one row: reveal lands on a wrapped line's first row (018 T12a/T13).
- `Ui.textChanged` takes any change as the pending request's: no source revision check (018 T12b).
- Text view catalogue test (`control-textview-catalogue`) compares against TextField on one start text, not the catalogue's own expected results.
- Grid: hover (`uiGridHover`) not called from mouseMove yet (017 T14a); cells shaped by `UiGridShaper` stand-in until the native shaper lands.
- 10M first screen still misses (decision 009); the shared-prefix tails (`domTail`) could also serve `GridOrder.build` and chunk min/max skips.
- Wrapped reveal fixed (175dd1e), two gaps left: inside a long line's chunk the caret's row is the chunk's first row (later rows unshaped); a caret over a viewport away is counted out of view, so reveal skips the row walk.
- Grid text sort on Windows and Linux is byte order (no collator): "Zoe" before "apple", "file10" before "file2". Use ICU there too (Windows 10 1903+ ships `icu.dll`; Linux `libicuuc`), or the platform's own compare (L054 evidence, 2026-12-19).
- Grid ties on macOS differ from Finder: "Apple" before "apple", "file02" before "file2". Break ICU ties at tertiary strength, lowercase first, and shorter digits first, to match `localizedStandardCompare` (L054 evidence).
- Playwright's WebKit hangs inside a key press on `ab سلام cd\nسلام` (← from byte 14, and ⌥→ from 0); check Safari with `tools/caret-compare/caret-test.html` and report to WebKit if it hangs too (fix/bidi-arrow-loop)
- Text view `textRtl` reads up to 64 KB on every arrow press when the text has no strong character in its first chunks; cache it by revision if it shows in a profile (fix/bidi-arrow-loop)
- Bidi fixtures not yet tests (docs/research/bidi-editor-fixtures.md): X-01 up/down goal x across mixed runs, S-04 double-click a token in Arabic text (needs the view's RTL line geometry), W-01 visible bidi-control markers (Trojan Source), K-01 RTL strings in code; X-02/X-03/X-04 need a real platform (test/bidi-fixtures)
- 2026-12-19 Grid (017 T20): a drag past the grid's edge steps one row per 60 ms wake (no speed by distance, no horizontal auto-scroll); `select` carries active and anchor rows only (the app reads `ui.gridSelection`).
- 2026-12-19 L056 enacted (017 T8c): identity holds across sorts, reversals, filters, appends and key changes on `GridOrder` (`tests/control-grid-order.test.byn`, 80 seeds, ops 3 and 4 on). Left: the grid side of T10c (`ui.gridReorder`, `ICells.rowId`, the top-row anchor kept on screen, generations).
- 2026-12-19 017 T8c: R48 merges at 1M with k = 10,000 take 22–27 ms headless (`merge_ms`, budget ≤ 10 ms): binary-search compares through `chunkOf` and the O(n) tail move dominate; a packed-key compare or galloping search, and the pool (T9a), are the next steps. A rename abandons its whole frozen chunk on Bayān 0.5.6 (number: 8 B × ≤ 65,536 rows = ≤ 512 KB; text: arena + 20 B a row, ≈ 2.9 MB for 24-byte keys); batch renames (`GridNumberColumn.setRows`) copy each touched chunk once.
- 2026-12-19 Check natively that ⌃-click on a grid arrives as button 0 + ctrl (T20a).
- 2026-12-19 017 T8c: a rename abandons its whole key chunk (≤ 512 KB number, ~2.9 MB text at 24-byte keys) until compaction; measure under a rename storm and cap it. `holdView` (view kept across a rebuild) has no test that fails without it. A row's group code is assumed never to change in place; check or assert it.
- 2026-12-19 Midad asks (from the Lawh review of its release/0.2.0, `~/Developer/ikhbat.org/handoff/lawh-midad-2026-12-19/`): AX text attributes (done, spec 018 R19c) + an "assistive tech active" signal (`Platform.axActive`); `CaretLayout.stops` without the per-run `bounds` rescan and `shapeRun` from a span without a copy; CoreText advances that agree with positions; driver out-of-window drags (done), momentum scrolls, menu chords, 1x/2x switch, a periodic wake that lets a script end; a tab bar; `UiTest.live` on the native backend.
- ⌘/⌃ chords on a non-Latin layout are named by the ASCII-capable layout's key only on macOS (`NativeKey.ascii`), and only macOS fills `PlatformEvent.code`: Windows needs the same, with the scan code in `code`, not the virtual key (spec 022; `MapVirtualKeyEx` against a Latin layout), GTK from the hardware keycode against group 0.
- 2026-12-19 Dalil asks still open (review, `~/Developer/ikhbat.org/handoff/lawh-dalil-2026-12-19/`): `process` in `ITaskWork` (Trash runs `/usr/bin/trash` per item on a UI-thread fiber); AX rows and cells for the grid (017 T23b, waits on T23a and the owner's L019/L039 call); column resize and reorder (T17, T18); bidi in cells (T14). Done 2026-12-19 (017 T20c): Space in `find`, cursor look, reveal above the bar, command chords first, model columns, one `uiFrame` for lists and grids.
- 2026-12-19 C1 (decision 012): record Windows' and GTK's native arrow behaviour in mixed-direction text before their backends ship (`Conventions.arrowStyle` is visual for both until then). Visual arrows in the text view step through a paragraph's visual order, not a wrapped row's, and a long line (over `TextLongLine.threshold()`) steps logically.
- 2026-12-20 Placeholder hints in text areas and text views are not placed at the text baseline (only single-line fields are, fix/dalil-return-placeholder).
- 2026-12-20 017 T14 follow-ups: no native screenshot of Arabic grid cells yet (ui-check-macos.sh); bracket mirroring untested (fake shaper); a cut Arabic letter keeps its joined form; spec 017 plan still names kit.ui.shape/TextOptions.ellipsis; grid bench (tmp/grid-bench) uncommitted and perf-check.sh doesn't cover grids; first screen +10% (10.6→11.6 ms at 1M).
- 2026-12-20 laws-check failed once (1 of 35, law not named in the tail) right after a full test run, then passed on rerun: find which law is flaky under load (L031 budget?).
- 2026-12-20 Menu items are `button` nodes (AX role button, not menuItem); `menuItem` could take Role.menuItem once press routing and the look's `menu button` rules follow.
- 2026-12-20 Text view gutter: line-mark tooltips kept but not shown (needs a per-rect tip, not per-node `setTooltip`); mark colours fixed light-mode system colours, not look tokens; glyph-run size is u16 so fractional font sizes round (widening touches GlyphSource.mask, atlas keys and every backend, not contained); current line number tinted only while focused (Xcode's unfocused behaviour unchecked); gutter click and marks not seen on screen.
- 2026-12-20 Grid tree rows (R59) and row looks (T13a) merged together by hand (disclosure takes the row look's faded colour): no screen check of either; AX records publish level only once T23b lands.
- 2026-12-20 017 T13a follow-ups: ::part(row-<look>)/::part(span-<look>) CSS not read (hard-coded until T13); ui.setRuns for labels; bold span is a double strike, not a bold face; changing a row look needs all columns re-asked; border-radius/margin-inline on rows skipped.
- 2026-12-20 Driven window: why a posted click once came back from AppKit at -3230x160 (posted 150x160) is unconfirmed: likely the event came back with no window (allowed above), whose location is in screen points, and the off-screen window sits about 3380 pt left. `mouseEvent` now tells the posted point, so a wrong AppKit point no longer shows. Not reproduced in 120 caret-mouse runs.
- 2026-12-20 Menu bar (011 R20): Windows (`HMENU`/accelerators) and GTK (`GMenu`/`GtkApplication` actions) backends not written; no screen check yet of the bar shown, a pointer pick, Services, the Window menu's list or ⌘Q's `quitRequest`; the bar's own order follows the OS language, not an in-app one (AppKit); help menu search and menu item icons not offered.

- 2026-12-20 Hover clears on leaving the window only via a plain move outside the content (appkit.byn `pointerIn`); an NSTrackingArea `mouseExited:` (class_addMethod, as drop.byn) would also catch a fast exit and a drag out (D5).
- 2026-12-20 Visual pass palette: a grid with `setGridHeader(false)` and a `fill` column in an auto-width `.modal` still shows its Key column cut and both scroll bars (grid's 100% width against the shrink-to-fit modal?); no row selected in a palette.
- 2026-12-20 Drag: Lawh's pre-answer default is move; ⌥ → copy and cross-volume → copy are the app's `acceptDrop` call (document in Dalil's grid), not Lawh's.

- 2026-12-20 Full-screen key fix (`lawhRestoreInput:`, window.byn) not seen on screen: entering full screen from a watching-mode window would show a Space, so the cause (first responder left on the window) is inferred, not observed. Check on an active session with Dalil.
- 2026-12-20 Smooth maximize: Window ▸ Fill/Center (`_zoomFill:`/`_zoomCenter:`) not seen to go through `LawhWindow`'s `setFrame:display:animate:` hook; checked only on a hidden window (no frame change at all). Rerun `tmp/zoom-probe/h.m` with `PROBE_SHOW=1` under with-screen --watching (doc 001, "Smooth-maximize check").
- 2026-12-20 release 0.2.0: after the cut, `scripts/release/cut.test.sh` fails ("dev tree is not X.Y.Z-dev") until dev moves to 0.3.0-dev; ship.sh does not bump dev's version.
- 2026-12-20 File actions (011 R23–R26): `Platform.share` not run natively (the picker's menu tracks the pointer; needs a session with the owner); `services()` gives English (`default`) names and lists Services turned off in Keyboard settings (read `pbs`'s `NSServicesStatus` defaults to filter); Windows (`SHAssocEnumHandlers`) and GTK (`g_app_info_get_all_for_type`, GIO tags) give empty lists.
- 2026-12-21 Field scrolling (011 R6c): a drag held still past a field's edge does not keep scrolling (no timed autoscroll; the caret follows each pointer move).
- 2026-12-21 Styled label runs (plan 012 item 12): `LabelSpan` has no italic, class name or per-cell colour runs. Italic needs a font trait on `Platform.shapeRun` (CoreText descriptor) or a shear in the raster, not a paint-time trick; a class name needs a sheet rule that reaches a sub-text run. A field's row ignores spans (its selection rects own its rects). Grid cells take `CellSpan` looks only (`match`, `strong`, `danger`): colour/bg/underline runs would go through `ICells.spans` and `GridPainter`. Spans are not published as AX text attributes (`AxLines` has no style table).
- 2026-12-22 A drag event's files (`PlatformEvent.files`) are joined by newlines, so a dropped file whose name holds a newline splits in two; `openFiles` uses zero bytes. Same in the pasteboard paths and tags (platform.byn, drop.byn).
- 2026-12-22 `Files.keepMetadata` and `Files.hidesContents` on Linux and Windows (they return false): mode and xattrs on Linux, `ReplaceFileW` on Windows.
- 2026-12-22 A local-socket hook so `midad --wait <file>` reaches a running instance (the later half of Midad's open-files ask, midad plan 023 Q5).
- 2026-12-22 Text view: lines over 64 KB (`TextLongLine`) paint plain: `TextMarks.refresh` skips them, so no styles or marks. Ask for the shaped chunks' range only.
- 2026-12-22 A wrapped line over 64 KB: a chunk coming into view costs ~25 ms (safe build, `TextWrap.wrap` on 8 KB), so its frames run over budget while scrolling fast (018 T13; seen in tests/control-textview-scroll.test.byn).
- 2026-12-22 Text view accessibility: a wrapped line over 64 KB mirrors only its rows on screen, so its earlier rows count as one and `AXLineForIndex` shifts while scrolling (`TextAccess.breakRows`).
- 2026-12-22 `TextAccess.resample` counts UTF-16 from byte 0 for each sample when a source has no `utf16Of` (quadratic on a big file): count from the last sample, or require `utf16Of` in the docs.
- 2026-12-22 Release timing gates (`gridKeyCells`, frame budgets, perf ceilings) fail when other sessions compile (load over 10 on 10 cores); `release-check.sh` should wait for a quiet machine or say the load beside a miss.
- 2026-12-23 `budget gallery 30 500 typing`: 40.1 G instructions, from 44.6 G (rules merged instead of sorted, accessibility records compacted in place). The library's extra since v0.2.0 was more kit rules per node and larger accessibility records. Left: records still copy as their lists grow (`Access.nodes`, `Table.axTree`, about 1 G; Bayān lists have no capacity). Judge this gate by instructions (0.2% apart under load), not by its 3,500 ms.
- 2026-12-23 Windows: T9-2..4 and L033 tests return at once there (one worker thread in Bayān 0.5.7); drop the early returns when Bayān spec 027 phase 2 ships. The app driver has no Windows transport.
- 2026-12-23 Input methods (018 T19): a press cancels the text being composed (R16) where TextEdit commits it: compare by hand.
- 2026-12-23 Marked text on a line over `TextLongLine.threshold()` (64 KB) is not drawn; its commit works.
- 2026-12-23 Dictation and other clients that ask the input view for text around the caret get only its own last letter
  (`attributedSubstringForProposedRange:` on `LawhInputView`), so they cannot convert text already typed.
- 2026-12-24 Text view gaps (018 R27a): a gap can't be tinted or hatched (VS Code hatches its diff filler).
- `ui.popUpMenu` (011 R31): not opened by hand yet (place, right-to-left menus' side, Return and Esc). Share and
  Services aren't in it, and its row of tag dots (`MenuBar.addTags`) hasn't been seen open either. The app draws its own menu where the
  system has none; the kit could draw one from the same `MenuBar`.
- Themes (owner, 2026-12-24): live reload of CSS in development builds, 0.5; the compiler stays in a tool beside the app
  (decision 020). `feat/theme-css` (CSS text read by the app) stays unmerged; its rules-as-data work in `emit.byn` may serve here.
- 2026-12-24 Grid ⌘C makes the whole TSV inside one frame: 79 ms for 100k rows × 5 cols, about 0.16 s at 200k. Slice it over frames or refuse sooner than 1M cells if an app meets it.
- 2026-12-24 Spec 020 (complete controls) and 021 (live reload) wait on answers in `tmp/questions.md` (8, 9); the
  recommended ones are taken until then. Then 020 T1 and 021 T4.
- 2026-12-24 `Ui.checkbox` has no mixed state, though the design language (5.3) and AX have one.
- 2026-12-24 The tab bar takes no keyboard; its "Close tab" is hard-coded English; tooltips don't follow a language change.
- 2026-12-24 Buttons and checkboxes take no action from an assistive app (only grid rows and text views do); `MacRole` calls
  a switch AXCheckBox where AppKit says AXButton (`node/ax.byn`).
- 2026-12-24 App layer, left by the review: a split's grip can stand half a pixel off for one frame on a height change;
  dropping a `Jobs` with work running leaves `Platform.working` up, so `settle` times out; a hidden dialog still blocks the
  window (`setShown`); closing a menu closes a dialog opened after it; `Cell.now` can be set without showing it.
- 2026-12-24 The API has no one handle for a labeled field (row and field are two); `Choice` is in spec 019 but not in
  `View`; `examples/api-l1` plans in `refresh` and should in `act`.
- 2026-12-24 `examples/proof-batch-rename*` and `proof-find*` aren't in `scripts/demo-check.sh`.
- 2026-12-24 Spec 023 (accessible everywhere, 0.6) waits on answers in `tmp/questions.md` (10); 32 open findings in `023-audit.md`.
- 2026-12-24 Grids, left by the review: `editCommit` can name a stale row when rows change before the app reads it (a row id,
  spec 017 R58, would settle it; `gridReorder` isn't built); `setSelection` holds to the last frame's row count; `beginEdits`
  stops at 256 rows without saying; scroll view records are never reused; input-method text typed between Return and the
  editor's opening is dropped.
- 2026-12-24 Text view, left by the review: on wrapped lines over 64 KB ↑/↓, Home/End and ⌘⌫ lay out the whole line, and its
  rows can differ from those shown (`textview-select.byn`); undo with `after` makes the first caret primary; gaps or line marks
  set just before an edit in the same frame land on the old line numbers; a refused edit can move the caret at a later change;
  `TextWrappedLine.hit` ignores a right-to-left row's inset.
- 2026-12-24 macOS: plain Page Up/Down does nothing in a text view; TextEdit scrolls and leaves the caret. Ask Midad, then do it.
- 2026-12-24 Spec 022 (Windows window, 0.7): run its two spikes with the next Windows check, then answer D1–D6 (`tmp/questions.md`).
- 2026-12-24 (midad ui-fuzz, board line closed as stale): rare `driven window lost script line` panic, seed 267 on `0b3d07b` (`midad/tmp/ui-fuzz/fail-267.txt`); passed on replay, never root-caused.
- 2026-12-24 context/speed: the generated `tests/*-cases.test.byn` (13.6 MB and 11 MB) compile on every `bayan test`, `--only` too; measure their share of the ~3.5 min, then consider their own gate.
- 2026-12-24 The guide's notes on the API, `docs/guide/api-notes.md`: 29, some done since (1, 2, 4, 14). Next: `--package lawh` for `tools/style` and `tools/l10n` (the guide needs `sed`), a reload for `Grid`, a press on a menu item closes its menu, a field beside a list in a column shrinks to 14 pt.
- 2026-12-24 Run `scripts/guide-check.sh` in the release gate; chapter 1 tells readers to use `dev` until 0.4 is out.
- 2026-12-24 Damage: Dalil's `recents: Reveal in Finder` fails L043's check at a right click (handoff `2026-12-24-2300-session-handoff.md`).

- [ ] spec 020: popup button and tall menu in the gallery, both macOS twins and goldens (light, dark, high contrast, Arabic)
- [ ] spec 020: measure popup opening time and memory per control (R87 to R89)
- [ ] spec 020: measure AppKit's popup keys in a key window (plan step 16)
- [ ] spec 020: every menu or popup opening grows memory (strings Bayān 0.5.8 does not free); measure on the native host
- Harf asks L1–L27: `docs/research/harf-asks-2026-12-27.md`. L25 first; bugs L12, L13, L17, L24 and `formats` without a default (L5) next.
- Adoptable controls from Midad and Dalil (path bar, path field with completion, quick-open picker, call tip, prompt with error): `docs/research/adoptable-controls-2026-12-27.md`.
- macOS look, owner list (menus, tabs, grid, split, materials, full sweep): `docs/research/mac-look-gaps-2026-12-27.md`. Next after the control audit.
- macOS look: a focused field's ring is thinner on the left than elsewhere (looks clipped) and its corners are not concentric with the field (owner, 2026-12-28, gallery).

## Owner's review, 2026-12-28

- [ ] Real toolbar, sidebar and search field on macOS (Dalil beside Finder): inset rounded sidebar, grouped toolbar
      items, window corners, scroll bar hidden at rest.
- [ ] Toolbar items adapt to width, as Finder's view switcher does: a pop-up when narrow, segments when wide, overflow
      menu last.
- [ ] Table and pane support Dalil needs: middle truncation, column minimum width, columns that hide when narrow, dimmed
      inactive pane.
- [ ] OS controls are first-class (decision 023): every control in `native-twins/macos/appkit-showcase/` reachable from
      Bayān/Lawh with its features, plus a way to mount any `NSView`.
- [ ] One design system for the drawn controls; choice pending (owner). Spec 011's tokens are the start.
- [ ] Contrast: white foreground text on dark blue background is hard to read (insufficient contrast) — review and choose higher-contrast color tokens (owner, 2026-12-31, gallery).

## Codebase audit follow-ups, 2027-01-01 (`docs/audits/2027-01-01-codebase-audit.md`)

- [ ] Audit P1: dead-key/marked-text check in `scripts/ui-check-macos.sh` & `scripts/driver-check-macos.sh` can skip while gate passes.
- [ ] Audit P1: wire Windows real-window checks, interactive UI cases (T15–T19), and automated `scripts/windows/uia-tree.ps1` run (T20–T22) into `scripts/windows-ui-check.sh` and `scripts/release-check.sh`.
- [ ] Audit P1: wire `scripts/guide-check.sh` into `scripts/release-check.sh`.
- [ ] Audit P2 (Windows): unchecked `calloc` in `windows/ax.byn:982,1056-1104` and partial `SAFEARRAY` leak in `windows/ax-text.byn:1225-1230`.
- [ ] Audit P2 (Windows parity): `clipboardHasImage`/`pastedImage`/`copyImage`/`wantImageDrops`/`droppedImage`, `blurRect`/`shadeRect`, `drawTurned`, `readDouble`/`writeDouble`, `announcePriority`, `setEdited`.
- [ ] Audit P2 (Render/Text): stale main-window pixels when lower popover detaches (`render/recorder.byn:336-355,446-462`), synthetic glyph bounds missing tall marks/descenders (`render/recorder.byn:704-716`), shadow removing clip (`render/recorder.byn:598-602`), hyphen side on LTR word in RTL paragraph (`shape/shape.byn:450-453`).
- [ ] Audit P2 (Tests/Scripts): wall-clock assertions in `tests/platform-ax-rules.test.byn:413-421` and `tests/control-textview-chunks.test.byn:375-391`; `scripts/with-screen.sh` lock races (`:35-40`); automate `check-hang-fail.sh`, `check-unicode-tables.sh`, `check-torture.sh`.

## Nightly fuzz findings, 2027-01-02 (from `--coverage --nightly` baseline on `754091c5`)

- [ ] `control-fuzz` seed 190 (`de-DE`, `tests/control-fuzz.test.byn:415`): `ax-fault X3 4294967296 AXWindow` (spec 023 R32) after 7 shrunk steps `f7,f7,click:id=746f67676c65,f7,tab,f6,f5`.
- [ ] `view-fuzz` seed 100 (`tests/view-fuzz.test.byn:464`): step 261, `key return: row 0 of 2 opened`.
