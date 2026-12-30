# 018 tasks — Text view
Spec `018-spec.md`, plan `018-plan.md`. One worker per task, in order unless a task says it can run beside another;
each ends with its tests green, the tasklist ticked and the window rolled (AGENTS.md "Finishing a task"). "Proves"
names the spec requirements and laws a task's tests cover. Tasks marked **screen** need an awake screen through
`scripts/with-screen.sh` and the owner's go-ahead; all others are headless. No task benchmarks rival editors.

## Phase 0 — Documents and prerequisites
- [x] T1 Spec, plan, tasks; revised after Neon's review (plan "Review").
- [x] T2 Laws L044–L053 as `docs/laws/<NNN>-<slug>.md`, `status: proposed`, statements from the spec's table, scope
  `src/kit/ui/control/textview*.byn`, `string-source.byn`, `popover.byn`. Also: confirm P8's Bayān dependency 1
  (`c_void*?` parameters in an `@exportC` IMP, shipped in Bayān 0.5.3) compiles on the pinned 0.5.6 (`bayan
  check` of a probe, no window); post the "lend a borrow to callbacks" ask (plan "AX and IME callbacks", draft
  line) to the board and `~/Developer/ikhbat.org/handoff/`. The owner enacts the laws.
- [x] T2b Renderer prerequisites, **shared with spec 017** (this is 017 T10a and T10b; tick them there too):
  - 017 T10a: `PaintInput.damage` rects, the headless whole-versus-damage compare, `LAWH_DAMAGE_CHECK` in tests; **done**
    (`tests/render-damage.test.byn`; grid wiring waits for grid paint);
  - 017 T10b: `grid_record_us` and `grid_present_us` recorded first, `PaintInput.contained`, batched runs, numbers
    after;
  - `present.byn:164-180`: the `glyphs` and `points` lists become presenter fields cleared per run (no list made
    per run); test: a 1,500-run frame allocates no list (allocation count);
  - `recorder.byn:320-325, 381-413`: an unchanged paint input at the same opacity keeps the chunk's lists; a
    changed one at opacity 1 is swapped, not copied; test: a scroll re-records the band with zero list copies, and
    the frame equals the copying version.
  **Done** (`tests/render-fast.test.byn`; numbers in `benchmarks/runs/2026-12-18-render.jsonl`, synthetic grid frame
  until grid paint exists). Proves L043 and the two micro-benchmarks for both specs.
- [ ] T2c **screen** P8 step 4: zero idle and the tick timer behind `wantTicks` (`poll` waits `distantFuture`),
  so the caret blink (R25) and R43's 0% idle have a timer to ride on. Gate: `ui-check-macos`, idle CPU 0% over
  10 s with no focused text, the blink at the system rate with one.

## Phase 1 — Headless core
- [x] T3 `textview.byn` types only: `ITextViewSource`, `ITextDecorations`, `TextEdit`, `TextEditRequest`,
  `EditCause`, `Selection`, `StyleSpan`, `TextMark`, `MarkKind`, `GutterMark`, `FoldRange`, `UiTextView`; in
  `tests/`: a string fake source, a recording source (every `edit` call kept), and a counting generated source
  ("200 MB": lines made from their index, nothing stored). No behavior.
- [x] T4 `textview-layout.byn` over a fake shaper: a line → runs → clusters → caret stops (merging Midad's
  `RowLayout` with `CaretLayout`), hit test, tabs, control and invalid-UTF-8 stand-ins, inline boxes (for later
  ghost, inlay, placeholder, marked text). Tests ported from Midad's `display` tests and spec 008's corpus.
  Proves R6, L049 (no wrap, no chunks).
- [x] T5 `textview-cache.byn` and the window: two-tier line cache, relocation on edits above, LRU at 4× the
  viewport; window of rows from a (line, row, px) anchor with 8 overscan. Needs T2b. Proves R1, R2, R3, R4 (no
  wrap), L044 (equal
  counts at 100 KB and the generated 200 MB), L050, L051.
- [x] T6 `textview-select.byn`: the selection set, normalization, mapping through changes, `setSelections`;
  the spec 006 catalogue moves per caret for every convention, goal x per caret, visual/logical bidi walk with
  affinity (spec 015's caret rules); ⌥-click add, column selection. Proves R8, R9, R10, L045 (fuzz vs a reference
  model, 10 000 carets); primary after a merge is the merged selection holding the old primary; the insertion bias
  of R9 (own caret after, other ends before, no-request changes leave every end before).
- [x] T7 `textview-edit.byn`: keys, text, paste, cut, drop, kill and yank → `TextEditRequest`; the pending request
  and its matching `textChanged`; `TextChange` checks (unsorted or overlapping refused); refused edits; the
  `command` event for keys the view does not own, before its defaults. Tests:
  - **unchanged edits:** the app applies the request as given and passes no `after` → selections equal the
    request's proposal (property over all causes, 1–10 000 carets);
  - **changed edits:** Return → Return + 4 spaces (carets after the spaces), `(` → `()` with the app's `after`
    (carets between), at 3 carets; the app reads `selections` after `textChanged` and finds them so;
  - **no-request change** at a caret (a reload inserting there) leaves the caret before the insertion.
  Proves R9, R11 (logic), R12, L046 (recording source fuzz).
- [x] T8 `textview-wrap.byn`: UAX #14 wrap with the whole line's levels, display rows, anchor with wrap, scroll bar
  estimate, resize without reshape; Home/End/arrows on wrapped rows as Midad's spec 013. Proves R4 (wrap), R5,
  R10 (wrapped), L051 with wrap.
- [x] T9 Long lines: chunks of 16 KB at grapheme boundaries, a **lazy** width sum (estimates from the font's
  average advance, exact on shaping, a Fenwick tree), the (chunk, x) horizontal anchor, horizontal window,
  per-chunk bidi over 64 KB, caret and hit test across chunk edges. Tests: opening the 1 MB line shapes ≤ 3
  chunks; replacing estimates during a horizontal fling keeps the visible glyphs still; all chunks shaped give
  the eager sum. Tests: 1 MB and 10 MB generated lines, mixed Arabic, a ZWJ
  family across a chunk edge. Proves R13, R14, R41 headless (key on the 1 MB line ≤ 3.5 ms, layout memory ≤ 64 MB
  at 10 MB), L044 on the long line, L049 across chunks.
  - Done: `textview-chunks.byn` `TextLongLine` (lines over 64 KB; 16 KB cuts at grapheme boundaries,
    after a space when near; Fenwick `TextWidthSum` with char count × `averageAdvance` estimates; (chunk, x) anchor;
    window ±1 chunk; per-chunk bidi at the first chunk's level; caret/hit across cuts) and
    `tests/control-textview-chunks.test.byn` (≤ 3 chunks on open, still glyphs in a fling, eager sum, 1 MB/10 MB, mixed
    Arabic, ZWJ edge, L044 per frame, L049 across chunks). Then (T9 wiring): `TextViewport` caches a line over the
    threshold as a `TextLongLine` (`ensureLong`, `frameLongs`, `scrollX`), wraps it by chunks (row Fenwick, `frameRows`,
    kept chunks rewrap from their bytes), applies changes inside it in place (`relong` → `TextLongLine.edit`: re-cuts
    the touched chunks plus a small neighbor, drops only their layout); word moves on a long line scan 16 KB windows
    (`wordAfterLong`/`wordBeforeLong`). Measured (`benchmarks/runs/2026-12-19-textview.jsonl`, run t9-a): layout
    6.8 MB at 10 MB (≤ 64 MB met); one key on the 1 MB line 5.4 ms median, safe build, fake shaper. Then (2026-12-19, run t9-b):
    chunks are **8 KB** (`textChunkBytes`), not 16: a key reshapes one chunk, so its cost follows the chunk size
    (16 KB 5.3 ms, 8 KB 2.5 ms, 4 KB 1.3 ms; layout 3.4 MB at 10 MB). `snap` and grapheme moves read small windows,
    and same-count edits update the cuts and Fenwick sums in place, so a key, a snap and a move read ≤ 64 KB. Open reads the whole line once (windows not kept).
- [x] T10 IME, headless: marked text state, inline run at every caret, underline styles; R16's transitions
  (`insertText` commits and clears in one step; `unmarkText` commits only non-empty marked text; cancel clears
  before `discardMarkedText`); script words `commit <hex>` and `cancel` beside P8 step 1's `marked` and `unmark`.
  Named cases: **`commit` then `unmark` at once commits once**; commit text differing from the marked text;
  `cancel` then `unmark` commits nothing; `marked ""` clears with no edit. Proves R15, R16, L047 (those cases plus
  generated IME scripts against the recording source). **Done** (`textview-ime.byn`,
  `tests/control-textview-ime.test.byn`; event lines `unmark`, `commit <hex>`, `cancel` and script keys `commit:<hex>`,
  `cancel`; the script key `unmark` still sends `marked`, which clears with no edit).
- [x] T11 `textview-paint.byn`: rects, squiggle paths and batched runs per band, the caret part node, current
  line, selection focused/unfocused, damage rects per change. Goldens LTR and RTL. **Blink test:** 20 blink ticks
  on a still view damage only the caret rects and call `read`, `styles` and `marks` 0 times (counting source,
  `LAWH_DAMAGE_CHECK` logic headless). Proves R25, L050 (blink), L053, L002 and L043 for the view.

## Phase 2 — The control
- [x] T12a The control: `ui.textView`, its parts (bands, text, caret, scroll bars, probes), the `uiFrame`
  overload, record, `textChanged`, `setSelections`, `selections`, `scrollTo`, reveal. Proves R1, R29 (reveal),
  L044 and L050 end to end, L051. (`tests/control-textview-node.test.byn`; the frame takes the shaper,
  `uiFrame(ref ui, to:, through: ref source, by: ref shaper)`; style probes with T15, horizontal reveal with T13.)
- [x] T12b Input routing and events: focus, keys and mouse wired to T6–T10 (`command` first, then the view's
  defaults), `copiesOnly`, events `selection`, `command`, `scrolled`, `contextMenu`, `imeState`, `submit`,
  `change`; the spec 006 catalogue as UiTest scripts through the view in `.document` mode, every convention.
  Proves R10–R12 end to end.
  - **Done:** `textview-input.byn` `uiHandle(ref ui, from:, to:, through:, by:, as:)`, `tests/control-textview-input.test.byn`,
    and `tests/control-textview-catalogue.test.byn` (all 174 rows of `editCatalogue` across `mac`, `windows`, and `gtk`
    through `ui.textView` in `.document` mode via `UiTest.fake` and `uiHandle`, compared against `TextField`). Fixed
    `ui.textView` to inherit `ui.convention`.
- [ ] T12c Platform text transfer: clipboard writes and reads of large text without a Bayān `string` per copy
  (bytes from the source in slices into the pasteboard), a 200 MB copy and paste in the fake host; then
  **screen**: drag and drop between apps (NSDraggingSource from a selection, NSDraggingDestination for text
  drops, answers through the window store as AX does), in-view drag already done in T12b. Proves R11 (drag across
  apps), R12 (paste, drop).
  - **Done, the clipboard:** ⌘C, ⌘X, ⌘V and the kit's Edit menu items in `ui.textView` use the platform's clipboard
    (`textview-transfer.byn`; `uiTextClipboard` for an app's own items). `Platform.beginClipboardText` /
    `addClipboardText` / `endClipboardText` and `openClipboardText` / `readClipboardText` / `closeClipboardText` move the
    text in 256 KB pieces; a paste over 1 MB is offered through `ITextViewSource.editLarge` with a `TextPaste` to read.
    `tests/control-textview-transfer.test.byn`; a private-pasteboard round trip in `native-string.test.byn`. 200 MB
    copied and pasted in the fake host: 213 MB peak footprint (the clipboard's one copy), 2.3 s with the test's checksums.
    The worker integration retest passed on Bayān 0.5.8 in 2.22 s; no new memory measurement.
  - **Left:** drag and drop between apps (screen).
- [ ] T13 `textview-scroll.byn` headless: wheel and precise deltas, momentum and phase lines in `kit.platform`
  script and fake host, rubber band, scroll bars (drag, page), autoscroll during a drag; the r2 fling as a script.
  Proves R28 (logic), L044 under the fling.
  - **Done** (`textview-scroll.byn`, `tests/control-textview-scroll.test.byn`): the kit's scroll bars on the view (drag,
    page, place in RTL, hidden when all fits), wheel both ways, the text held to its end, sideways reveal of the caret,
    autoscroll of a held drag by ticks, long lines (T9) painted, wrapped or not, L044 for thumb, wheel and held drag.
  - **Left**: phase lines and momentum in `kit.platform`'s script and fake host, rubber band, the r2 fling as a script.
- [ ] T14 Gutter: line numbers (digits rule), marks from `gutter`, `gutterClick`, line selection by number drag; RTL
  on the right. Proves R26, L053 (gutter).
- [ ] T15 Styles and the highlighting hook: `ui.textLook`, `token-*` parts with prefix fallback, style probes,
  `controls.css` section for `textview`; `styles` asked per laid line; shifting through changes;
  `decorationsChanged`. Tests: a fake highlighter that colors keywords; typing inside a keyword keeps its color
  before the app answers; recolor of all visible lines ≤ 1 ms. Proves R20, R21, L011 and L012 for view parts.
  - **Done:** all of the above (`textview-look.byn`, `textview-marks.byn`, `tests/control-textview-styles.test.byn`);
    looks set `color`, `background-color`, `font-weight` (bold is a second strike).
  - **Left:** `font-style` and `text-decoration` in a look (R20): Lawh's CSS computes neither yet (an `.underline` mark
    draws a line today); decorations on a line over 16 KB, whose glyphs the view does not paint yet.
- [x] T16 Marks: highlights, squiggles, underline, box; ghost text (incl. multi-line) and inlays as inline boxes;
  `inlayClick`. Tests: 460k generated matches cost only visible ones (≤ 1 ms); AXValue, copy and caret moves equal
  with and without ghost and inlays. Proves R22, R23, R24, R38 (headless), L048.
  - **Done:** highlights, underline, box and squiggles by look; asked per laid line, shifted through edits
    (`textview-marks.byn`, `tests/control-textview-marks.test.byn`); the 460k matches test (R22, R38 headless).
  - **Done (L4 of plan 025):** `.ghost`, `.inlay`, `inlayClick` and `.hidden` (`textview-inserts.byn`): laid as inline
    boxes, on wrapped rows too; a ghost's further lines are rows under its line (R23, R24, L048).
  - **Left:** lines over 64 KB show their hidden bytes and no ghost or inlay.
- [x] T17 Folds: `folds` → hidden rows, chevrons, placeholders, `foldToggle`, nested folds, caret skipping,
  O(log folds) line ↔ row. Proves R27, L048 (folds), L051 with folds.
  (`textview-folds.byn`, `tests/control-textview-folds.test.byn`.)
- [x] T17a Blank rows (R27a, asked by Midad 2026-12-23): `ui.setGaps`. `textview-gaps.byn`,
  `tests/control-textview-gaps.test.byn`.
- [x] T17b Logs (R4a, asked by Dalil): `ui.textLog`, `ui.setFollowEnd`. `textview-log.byn`,
  `textview-log.test.byn` (200 seeds against plain strings), `tests/control-textview-log.test.byn`.
- [x] T17c A line's shape (R5a, asked by Midad): `ITextViewSource.shape`, `LineShape`.
  `tests/control-textview-shape.test.byn`.
- [x] T17d Blocks (R27b, asked by Midad): `ui.setTextBlocks`. `textview-blocks.byn`,
  `tests/control-textview-blocks.test.byn`.
- [ ] T17b Minimal demo harness `src/demos/textview` (before any screen task): a generated source (sizes 100 KB to
  200 MB, one-line 1 MB and 10 MB), a file source, Midad's `Look.editor`, wrap toggle, a fake highlighter, find
  highlights, a "904 carets" command, folds; `--bench type|find|carets|fling|drag|longline|idle`, `live` frame
  lines; headless snapshot only here. T18–T20b and T27 run against it; T26 grows it.

## Phase 3 — Native: IME, accessibility, scrolling
- [ ] T18 **screen** Scroll phases in the macOS host (`phase`, `momentumPhase` into `PlatformEvent`); the r2 fling
  and drag against the T17b demo on ts-100k, log-10m and big-200m, wrap off and on. Gate R40 (0 dropped).
- [x] T19 **screen** IME in the host: P8 steps 5–6 (NSTextInputClient on `LawhInputView`; `insertText:`,
  `setMarkedText:`, `unmarkText` push event lines; `markedRange`, `selectedRange`, `firstRectFor…`,
  `characterIndexForPoint:`, `attributedSubstring…` answer from the window store the kit pushes) routed to the
  focused view. Checks: Kotoeri and Pinyin
  by hand (the r2 probe cannot drive an IME, lessons 2026-12-18: select the source from an LSUIElement app), dead
  keys, Press-and-Hold, the candidate window at the caret, the committed text in the source and the saved demo
  file. Proves R15–R17 natively, L047 natively.
  **Built 2026-12-23** (`feat/native-ime`), another way than P8 planned: the input view stays an NSTextView, whose marked
  text `NativeHost.collect` reads after each key; its subclass `LawhInputView` overrides only
  `firstRectForCharacterRange:actualRange:` (decision 019). Dead keys pass in a driven window (`ui-check-macos.sh`
  compose), drawing and caret in `tests/control-textview-preedit.test.byn`. Tried by hand 2026-12-24 beside a
  plain NSTextView: Kotoeri, Pinyin and press-and-hold give the same text (press-and-hold after a fix).
- [x] T20a The AX mirror, headless: the text capability in `PlatformAxNode` (AXNumberOfCharacters,
  AXSelectedTextRanges, AXInsertionPointLineNumber, AXVisibleCharacterRange, AXPlaceholderValue, the search
  subrole), AXSelectedTextChanged and AXValueChanged with VoiceOver's user-info keys; `textview-access.byn` builds
  the mirror (text, base, row starts and rects, line samples, IME fields), updates it per `TextChange`, re-centers
  it, and answers every parameterized attribute from it, with `axMiss` for out-of-mirror asks; a recording store
  stands in for the dictionary. Tests:
  - a source ≤ 1 MB: the mirror is the whole text; every answer equals the source (L052);
  - **a source over 16 MB** (the generated 200 MB): the mirror is ≤ 1 MB around the viewport; AXStringForRange and
    AXLineForIndex inside it are exact; outside, AXLineForIndex is within 1,024 lines and AXStringForRange returns
    only the mirrored part, an `axMiss` is queued, and after one frame the same asks are exact; AXNumberOfCharacters
    is the full UTF-16 length throughout; typing updates the mirror by range, not rebuild.
  Proves R18, R19, R19a, L052 (inside the mirror; outside after the `axMiss` frame).
  - **Done** (`src/kit/platform/ax-text.byn` `PlatformAxText`: the mirror and every answer, here so the macOS host can use
    them; `textview-access.byn` `TextAccess`: builds it, updates it per `TextChange`, moves it;
    `tests/control-textview-access.test.byn`). `Platform.publishText(ref PlatformAxTextUpdate)` carries each frame's
    difference; the fake keeps the mirrors in `publishedTexts` and turns an ask outside one into the event
    `ax miss <key> <start> <length>`, which `uiHandle` takes. Nothing is built while `Platform.axActive()` is false.
    Every view is mirrored, not only the focused one. Lines are sampled at most 1,024 apart. The placeholder and the
    search subrole come from `ui.setAccess(view, to: AxCaps { placeholder:, search: })`.
    Fake host, safe build: first mirror 6 ms at 1 MB (whole), 2 ms at 200 MB (400 KB); a key frame costs 0.1 ms more
    than with no assistive app; a still frame nothing.
  - **Limits:** a wrapped line counts as one row until it has been on screen (its breaks need layout), so with wrap on
    line numbers below it grow as it is first shown; AXBoundsForRange gives whole rows and AXRangeForPosition a place by
    share of the row's width; AXStyleRangeForIndex is the whole mirror until T15's styles are in it.
- [ ] T20b **screen** AX in the host: P8 step 7 and the element subclass (shared with 017 T23a; build it once)
  answering from the window store T20a fills (`NativeHost.publishText`, a no-op today: `apply` each update to a
  `PlatformAxText` per element key, return its answers, post `update.note` with `userInfo`'s keys, queue `takeMisses` as
  `ax miss`; check the user-info numbers against VoiceOver; `axClientSeen` is only noticed by an element that already has
  the text capability, so a client other than VoiceOver needs the text class on every text view); axprobe reads value, line for index, range for line, string and
  bounds for range on the demo, inside and outside the mirror of a 200 MB file (`scripts/ax-text-check-macos.sh`); mirror update ≤ 0.3 ms per key on
  1 MB, re-center ≤ 2 ms. Then the VoiceOver hands-on (spec "Hands-on" 2) against TextEdit, including read-all past
  the mirror's edge. Proves R18–R19b natively; closes the r2 `ax` row (`value_chars > 0`, caret line right). Not
  blocked by Bayān.
  - Built 2026-12-22 (`macos/ax-mirror.byn`, `demo/text-ax`). Host cost measured in a safe build on a busy machine: a key
    0.09 ms, a new 1 MB mirror 2.2 ms. Open: that last 0.2 ms, the VoiceOver hands-on against TextEdit (read-all past the
    mirror's edge, the user-info numbers), so the box stays unticked.
- [ ] T20c **screen**, **blocked on Bayān** ("Midad fully ready" item 23): exact AX and IME answers outside the
  mirror by lending the loop's state to the IMPs; the mirror stays for the window. Proves L052 everywhere without
  the `axMiss` frame.

## Phase 4 — Companions
- [ ] T21 Text-range anchors: `OverlayKind.popover` with a (view, range) anchor, placement below/above, edge
  shifting, follow scroll and edits in the same frame, hide out of view; `textAnchor`, `rangeRects`. UiTest:
  scroll the anchor out and back; window edge flips. Proves R33, L053 (placement).
- [ ] T22 Completion popup: list rows with kind icon, matched-character highlight, detail line, side pane; key
  routing (only the listed keys while open), `completionAccept`, Esc closes only the popup, focus never moves; AX
  list linked from the text element. Proves R34.
- [ ] T23 Hover card and signature help: hover delay and range tracking, `hover` event, `.hover` and `.signature`
  popovers holding styled labels, scroll when tall. Proves R35.

## Phase 5 — Lawh's fields and Dalil's users
- [x] T24 `StringTextSource` and `UiField` on the view (plan steps 1–2): fields and areas in `.singleLine` and
  `.area`; `TextField` as a facade. Gate: every existing `TextField`, `UiField`, spec 006 and spec 015 test passes
  unchanged, the gallery's goldens are equal. Retired files go to a cleanup script (conventions). Proves R30, R31.
- [x] T25 Dalil's users: a rename example (name without extension selected, Esc reverts, commit on Return and
  focus loss) and a search box (AXSearchField, `change` per committed edit, none while composing, clear part) in
  the gallery; spec 017's grid editor tests run against the view through `UiField` (note in 017 R21). Proves R32.

## Phase 6 — Budgets and handoff
- [ ] T26 The T17b demo grown: completion, hover, signature, ghost text, inlays, gutter marks, rename field and
  search box. Headless numbers recorded with `tools/budget`
  (suite `textview`, appended to `benchmarks/runs/`): R37, R38, R39, R41, R42, R43 (view parts).
- [ ] T27 **screen** End-to-end budgets on the demo with the r2 probes (typing, find, carets, fling, drag, long
  line, memory over 10 min, idle CPU); report `benchmarks/reports/<date>-textview-1.md` with hands-on notes 1–4.
  Gate: R36–R43 on the demo. Internal numbers only.
- [ ] T28 Midad handoff: walk the spec's "Midad fully ready" table; every Lawh line proven, every Bayān line done
  or its fallback accepted by the owner; then a handoff bundle in `~/Developer/ikhbat.org/handoff/` (API, a Midad
  source example over its rope, undo with `before`/`after`, folds and highlighting example) and one board line.
  Only when the owner says the table is complete.
