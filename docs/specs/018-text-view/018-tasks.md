# 018 tasks — Text view
Spec `018-spec.md`, plan `018-plan.md`. One worker per task, in order unless a task says it can run beside another;
each ends with its tests green, the tasklist ticked and the window rolled (AGENTS.md "Finishing a task"). "Proves"
names the spec requirements and laws a task's tests cover. Tasks marked **screen** need an awake screen through
`scripts/with-screen.sh` and the owner's go-ahead; all others are headless. No task benchmarks rival editors.

## Phase 0 — Documents and prerequisites
- [x] T1 Spec, plan, tasks.
- [ ] T2 Laws L044–L053 as `docs/laws/<NNN>-<slug>.md`, `status: proposed`, statements from the spec's table, scope
  `src/kit/ui/control/textview*.byn`, `string-source.byn`, `popover.byn`. Also: check P8's Bayān dependency 1
  (nullable `c_void*?` in a callback) on the pinned 0.5.6 with the existing probe (`tmp/callbacks-probe/`, no
  window: compile only); post a board line to Bayān if it still fails. The owner enacts the laws.

## Phase 1 — Headless core
- [ ] T3 `textview.byn` types only: `ITextViewSource`, `ITextDecorations`, `TextEdit`, `TextEditRequest`,
  `EditCause`, `Selection`, `StyleSpan`, `TextMark`, `MarkKind`, `GutterMark`, `FoldRange`, `UiTextView`; in
  `tests/`: a string fake source, a recording source (every `edit` call kept), and a counting generated source
  ("200 MB": lines made from their index, nothing stored). No behavior.
- [ ] T4 `textview-layout.byn` over a fake shaper: a line → runs → clusters → caret stops (merging Midad's
  `RowLayout` with `CaretLayout`), hit test, tabs, control and invalid-UTF-8 stand-ins, inline boxes (for later
  ghost, inlay, placeholder, marked text). Tests ported from Midad's `display` tests and spec 008's corpus.
  Proves R6, L049 (no wrap, no chunks).
- [ ] T5 `textview-cache.byn` and the window: two-tier line cache, relocation on edits above, LRU at 4× the
  viewport; window of rows from a (line, row, px) anchor with 8 overscan. If 017 T10a/T10b are not merged, build
  them here as 017's plan says (damage rects, contained fast path). Proves R1, R2, R3, R4 (no wrap), L044 (equal
  counts at 100 KB and the generated 200 MB), L050, L051.
- [ ] T6 `textview-select.byn`: the selection set, normalization, mapping through changes, `setSelections`;
  the spec 006 catalogue moves per caret for every convention, goal x per caret, visual/logical bidi walk with
  affinity (spec 015's caret rules); ⌥-click add, column selection. Proves R8, R9, R10, L045 (fuzz vs a reference
  model, 10 000 carets).
- [ ] T7 `textview-edit.byn`: keys, text, paste, cut, drop, kill and yank → `TextEditRequest`; refused edits; the
  `command` event for keys the view does not own, before its defaults. Proves R11 (logic), R12, L046 (recording
  source fuzz).
- [ ] T8 `textview-wrap.byn`: UAX #14 wrap with the whole line's levels, display rows, anchor with wrap, scroll bar
  estimate, resize without reshape; Home/End/arrows on wrapped rows as Midad's spec 013. Proves R4 (wrap), R5,
  R10 (wrapped), L051 with wrap.
- [ ] T9 Long lines: chunks of 16 KB at grapheme boundaries, width prefix sums, horizontal window, per-chunk bidi
  over 64 KB, caret and hit test across chunk edges. Tests: 1 MB and 10 MB generated lines, mixed Arabic, a ZWJ
  family across a chunk edge. Proves R13, R14, R41 headless (key on the 1 MB line ≤ 3.5 ms, layout memory ≤ 64 MB
  at 10 MB), L044 on the long line, L049 across chunks.
- [ ] T10 IME, headless: marked text state, inline run at every caret, underline styles, commit as `.imeCommit`,
  cancel on Esc, focus loss and click; script words `commit <hex>` and `cancel` beside P8 step 1's `marked` and
  `unmark`. Proves R15, R16, L047 (generated IME scripts against the recording source).
- [ ] T11 `textview-paint.byn`: rects, squiggle paths and batched runs per band, caret chunk, current line,
  selection focused/unfocused, damage rects per change. Goldens LTR and RTL. Proves R25, L053, L002 and L043 for
  the view (`LAWH_DAMAGE_CHECK` logic headless).

## Phase 2 — The control
- [ ] T12 The node: `ui.textView`, parts, `uiFrame` overload, focus, keys and mouse wired to T6–T10, events
  (`selection`, `command`, `scrolled`, `contextMenu`, `imeState`, `submit`, `change`), `textChanged`,
  `setSelections`, `scrollTo`, reveal and `copiesOnly`. UiTest scripts for the 006 catalogue through the view in
  `.document` mode. Proves R1, R11, R12, R29, L044 and L050 end to end.
- [ ] T13 `textview-scroll.byn` headless: wheel and precise deltas, momentum and phase lines in `kit.platform`
  script and fake host, rubber band, scroll bars (drag, page), autoscroll during a drag; the r2 fling as a script.
  Proves R28 (logic), L044 under the fling.
- [ ] T14 Gutter: line numbers (digits rule), marks from `gutter`, `gutterClick`, line selection by number drag; RTL
  on the right. Proves R26, L053 (gutter).
- [ ] T15 Styles and the highlighting hook: `ui.textLook`, `token-*` parts with prefix fallback, style probes,
  `controls.css` section for `textview`; `styles` asked per laid line; shifting through changes;
  `decorationsChanged`. Tests: a fake highlighter that colors keywords; typing inside a keyword keeps its color
  before the app answers; recolor of all visible lines ≤ 1 ms. Proves R20, R21, L011 and L012 for view parts.
- [ ] T16 Marks: highlights, squiggles, underline, box; ghost text (incl. multi-line) and inlays as inline boxes;
  `inlayClick`. Tests: 460k generated matches cost only visible ones (≤ 1 ms); AXValue, copy and caret moves equal
  with and without ghost and inlays. Proves R22, R23, R24, R38 (headless), L048.
- [ ] T17 Folds: `folds` → hidden rows, chevrons, placeholders, `foldToggle`, nested folds, caret skipping,
  O(log folds) line ↔ row. Proves R27, L048 (folds), L051 with folds.

## Phase 3 — Native: IME, accessibility, scrolling
- [ ] T18 **screen** Scroll phases in the macOS host (`phase`, `momentumPhase` into `PlatformEvent`); the r2 fling
  and drag against the demo (T26's) on ts-100k, log-10m and big-200m, wrap off and on. Gate R40 (0 dropped).
- [ ] T19 **screen** IME in the host: P8 steps 5–6 (NSTextInputClient on the input view, `firstRectFor…` from
  `textAnchor`, `characterIndexForPoint` from the hit test) routed to the focused view. Checks: Kotoeri and Pinyin
  by hand (the r2 probe cannot drive an IME, lessons 2026-12-18: select the source from an LSUIElement app), dead
  keys, Press-and-Hold, the candidate window at the caret, the committed text in the source and the saved demo
  file. Proves R15–R17 natively, L047 natively.
- [ ] T20a Publisher, headless: the text capability in `PlatformAxNode` (AXNumberOfCharacters,
  AXSelectedTextRanges, AXInsertionPointLineNumber, AXVisibleCharacterRange, AXPlaceholderValue, the search
  subrole), AXSelectedTextChanged and AXValueChanged with VoiceOver's user-info keys, and
  `textview-access.byn` answers for every parameterized attribute. Proves R18, R19, R19a, L052 (dump vs fake).
- [ ] T20b **screen** AX pull in the host: P8 step 7 and the element subclass (shared with 017 T23a; build it once)
  answering the parameterized attributes from T20a; axprobe reads value, line for index, range for line, string
  and bounds for range on the demo. Then the VoiceOver hands-on (spec "Hands-on" 2) against TextEdit. Proves
  R18–R19b natively; closes the r2 `ax` row (`value_chars > 0`, caret line right).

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
- [ ] T24 `StringTextSource` and `UiField` on the view (plan steps 1–2): fields and areas in `.singleLine` and
  `.area`; `TextField` as a facade. Gate: every existing `TextField`, `UiField`, spec 006 and spec 015 test passes
  unchanged, the gallery's goldens are equal. Retired files go to a cleanup script (conventions). Proves R30, R31.
- [ ] T25 Dalil's users: a rename example (name without extension selected, Esc reverts, commit on Return and
  focus loss) and a search box (AXSearchField, `change` per committed edit, none while composing, clear part) in
  the gallery; spec 017's grid editor tests run against the view through `UiField` (note in 017 R21). Proves R32.

## Phase 6 — Budgets and handoff
- [ ] T26 Demo `src/demos/textview`: a rope-like generated source and a file source, Midad's `Look.editor`, wrap
  toggle, fake highlighter, find highlights, 904-caret command, completion, hover, folds; `--bench
  type|find|carets|fling|drag|longline|idle`, `live` frame lines. Headless numbers recorded with `tools/budget`
  (suite `textview`, appended to `benchmarks/runs/`): R37, R38, R39, R41, R42, R43 (view parts).
- [ ] T27 **screen** End-to-end budgets on the demo with the r2 probes (typing, find, carets, fling, drag, long
  line, memory over 10 min, idle CPU); report `benchmarks/reports/<date>-textview-1.md` with hands-on notes 1–4.
  Gate: R36–R43 on the demo. Internal numbers only.
- [ ] T28 Midad handoff: walk the spec's "Midad fully ready" table; every Lawh line proven, every Bayān line done
  or its fallback accepted by the owner; then a handoff bundle in `~/Developer/ikhbat.org/handoff/` (API, a Midad
  source example over its rope, undo with `before`/`after`, folds and highlighting example) and one board line.
  Only when the owner says the table is complete.
