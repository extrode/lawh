# 015 — BiDi input
Status: draft by Neon (neon-think1, 2026-12-17) from the P9 line and a code read; not yet reviewed or approved
Created: 2026-12-17

Inputs:
- `work/tasklist.md` line P9 (owner 2026-12-13): per-paragraph base direction and alignment in fields and areas, "Insert Unicode control character" submenu, macOS Edit > Writing Direction menu, caret/selection at paragraph edges, torture tests.
- Existing text and edit code:
  - `src/kit/ui/text/bidi.byn`: `Bidi.resolve`, `BidiBase` (`ltr`/`rtl`/`detect`), `Resolver.firstStrongLevel` (~line 529), `resolveParagraph` (~line 445), `resolveExplicit` (~line 582), `resolveBrackets` (~line 823), `maxDepth = 125`.
  - `src/kit/ui/text/caret.byn`: `CaretLayout.stops`, `CaretStops.offset` (lines 34–49).
  - `src/kit/ui/edit/field.byn`, `layout.byn`, `commands.byn`, `bindings.byn`, `convention.byn`.
  - `src/kit/ui/control/field.byn` (`UiField.rects`, `uiStrong`), `area.byn`, `ui.byn` (`noteText`, `syncRows`, `lefts` alignment at lines 3018–3032).
- Related specs and backlogs: spec 002 (`kit.ui.text`), spec 006 (text-editing defaults), spec 008 (text torture), spec 009 (text field engine), spec 012 (localization `direction: auto`), spec 014 (`UiTest.live`), and `work/todo.md`.

## Problem
`kit.ui.text` resolves UAX #9 levels and visual runs, and `TextField` moves visually through `CaretStops`, but bidirectional editing is incomplete in five ways:
1. `FieldLayout` hardcodes `Bidi.resolve(text, as: .detect)` (`src/kit/ui/edit/layout.byn:181, 214, 242`). Fields and areas cannot override base direction (`auto` / `ltr` / `rtl`), and `BidiBase.detect` always falls back to LTR (`0`) for empty or neutral-only paragraphs (`bidi.byn:543`), ignoring an RTL field or locale.
2. `TextField` stores only a logical byte offset (`caret`, `anchor`) with no affinity. At a run boundary, one logical byte maps to two visual positions, so the caret cannot show a split indicator or remember which side of the boundary the user arrived from.
3. `UiField.rects` (`src/kit/ui/control/field.byn:43`) and `ui.byn:3018–3029` align RTL rows only via `measurer.rtl`, without explicit `start`/`end` alignment tied to each paragraph's resolved base direction.
4. There are no editing commands to insert Unicode BiDi control characters or to change base/selection writing direction (macOS `Edit > Writing Direction`).
5. No torture suite exercises BiDi editing edge cases (empty/neutral paragraphs, numbers in Arabic, mirrored brackets, 125-deep isolates, invisible control characters) through both `TextField` and `UiTest.live`.

## Goals
- Per-paragraph base direction (UAX #9 P2/P3, like CSS `unicode-bidi: plaintext`) and per-field direction override (`auto` / `ltr` / `rtl`) in both single-line fields and multi-line areas.
- Predictable caret movement, affinity, split-caret rendering, selection, and Home/End behavior at paragraph edges and direction boundaries.
- Logical `start`/`end` alignment that follows each paragraph's resolved base direction.
- Full support for inserting, navigating, selecting, and deleting the 14 standard Unicode BiDi/zero-width control characters, plus writing-direction commands.
- Two-phase delivery so headless logic, controls, keyboard handling, and `UiTest.live` tests ship immediately without waiting on native menus.

## Non-goals
- Soft-wrapped multi-line paragraphs (owned by spec 009; this spec keeps one paragraph per hard-broken `\n` line, and its caret affinity design is compatible with spec 009 R13).
- Native context menus and native menu bars in Phase 1. Both are M3 controls not yet built, and native macOS menus require Bayān FFI callbacks (`work/todo.md`).
- Rich-text direction attributes stored out-of-band per run. Selection writing direction uses plain-text Unicode isolate controls (`LRI`/`RLI`/`FSI`…`PDI`).
- OS IME preedit composition (`setMarkedText:`, tracked in `work/todo.md` and spec 009 R16).

## Phasing
- **Phase 1 (headless + controls + fake platform):**
  - `kit.ui.text`: fallback level for `.detect`, split-caret boundary helpers.
  - `kit.ui.edit`: `FieldDirection` (`auto`/`ltr`/`rtl`), per-paragraph base direction, caret affinity, control-character insertion and writing-direction `EditCommand`s, visual/logical edge rules.
  - `kit.ui.control`: per-paragraph alignment (`start`/`end`), split-caret painting in `UiField.rects`, API setters on `Ui`.
  - Tests: unit tests, BiDi torture suite, and fake-platform end-to-end tests via `UiTest.live` (spec 014).
- **Phase 2 (menus — blocked on M3 menu controls + Bayān FFI callbacks):**
  - "Insert Unicode control character" context submenu on right-click / context-menu key in fields and areas.
  - macOS `Edit > Writing Direction` menu bar items and `NSResponder` action wiring (`makeBaseWritingDirection*:` and `makeTextWritingDirection*:`).

## Requirements

### Per-paragraph base direction and alignment (Phase 1)

- **R1 — Explicit field direction and per-paragraph P2/P3.**
  A field or area has a `FieldDirection` setting: `auto` (default), `ltr`, or `rtl`.
  - Under `ltr` or `rtl`, every paragraph resolves with `BidiBase.ltr` (level 0) or `BidiBase.rtl` (level 1).
  - Under `auto`, each paragraph independently resolves by UAX #9 P2/P3 (like CSS `unicode-bidi: plaintext`), skipping nested isolates.
  - *Decision (empty and neutral-only paragraphs):* When `auto` finds no strong character (`L`, `R`, `AL`) outside isolates, the paragraph takes the **field's inherited default direction** (from its resolved CSS/locale direction, `ltr` or `rtl`), not the previous paragraph's direction. Justification: matches CSS `unicode-bidi: plaintext`, matches `uiStrong` returning `.inherit` (`src/kit/ui/control/field.byn:119`), ensures an empty Arabic-locale field starts right-aligned, and keeps paragraph resolution O(paragraph) with no backward scan across lines.
  - *Changes:*
    - `src/kit/ui/text/bidi.byn`: add `BidiBase.detectRtl` (or a `fallback: u8` parameter to `resolveParagraph` at line 424 and `firstStrongLevel` at line 529, returning `fallback` instead of `0` at lines 535, 538, 543).
    - `src/kit/ui/edit/layout.byn`: store `FieldDirection` and fallback direction on `FieldLayout`; pass the resolved `BidiBase` in `keep` (line 181), `laidOutLine` (line 214), and `make` (line 242); expose `lineBaseLevel(i64 line) -> u8`.
    - `src/kit/ui/edit/field.byn`: add `public FieldDirection direction = .auto` and `public bool defaultRtl = false` on `TextField`; invalidate `layout` cache when changed.
    - `src/kit/ui/control/ui.byn`: add `setFieldDirection(NodeId, to: FieldDirection)` and pass the node's resolved inherited direction into `UiField.field.defaultRtl`.

- **R1a — A field holding a path (built).** `ui.setPathField(field, to: true)` resolves the field's line with
  `Bidi.resolvePath`: a left-to-right paragraph whose parts between `/` and `\` are each resolved alone, by their first
  strong character, as UAX #9 HL4 allows; the same as isolating each part, with no marks in the text. So Arabic
  names next to each other keep the path's order. Shaping, caret stops, clicks, selection and arrows all use it; a word
  arrow goes the way it points in every part. The line starts at the start edge of the field's `direction`, whatever its
  names: at the right in an RTL window, at the left with `direction: ltr`. Fields only, not areas (Midad's ask).

- **R2 — Logical `start`/`end` alignment per paragraph.**
  In a field or area, `text-align: start` (default) aligns each paragraph to the left when its resolved `baseLevel` is even (0) and to the right when odd (1). `text-align: end` aligns to the opposite edge. `left`/`right`/`center` stay physical.
  - *Changes:*
    - `src/kit/ui/control/ui.byn` (`lefts` computation at lines 3018–3029): compute each row's `left` offset from `fields[i].field.layout.lineBaseLevel(x)` and the field's computed `text-align` (`start`/`end`/`left`/`right`/`center`), rather than `measurer.rtl(texts[t].paragraph)`.
    - `src/kit/ui/control/ui.byn` (`noteText` at line 810): keep `uiStrong` for single-line labels; for multi-line areas, set each row's own direction from its paragraph's `baseLevel`.

### Caret, affinity, split caret, and navigation (Phase 1)

- **2026-12-19, owner decision (decision 010):** R3's split caret is dropped. R4 is replaced by "logical moves,
  browser placement; per-paragraph direction": ←/→ pass one grapheme in memory order (mapped by the text's
  direction, its first strong character; amended the same day: Chromium maps by the caret line's, which loops at a
  paragraph of the other direction), the caret is drawn at Chromium's spot (the leftmost of the byte's two edges), and
  each paragraph takes its direction from its first strong character. A paragraph with no strong character (an empty
  one too) is LTR and left-aligned, as in Chromium; it does not follow the paragraph before. A3 and A4 below are
  superseded by this.
- **R3 — Caret affinity and split caret at direction boundaries.**
  `TextField` tracks `CaretAffinity` (`upstream` or `downstream`) alongside `caret`.
  - When `caret` sits at a logical byte shared by two adjacent runs of different embedding levels (a run boundary), it has two visual positions: the **primary caret** (at the edge of the run matching the current affinity / typing direction) and the **secondary caret** (at the edge of the opposite run).
  - `UiField.rects` paints the primary caret at full height and the secondary caret as a distinct indicator (e.g., half-height or flagged top/bottom notch in `ink`, matching macOS/GTK split-caret conventions) when the two visual x positions differ by more than `caretWidth`.
  - *Changes:*
    - `src/kit/ui/text/caret.byn`: add `CaretStops.visualPositions(i64 logicalByte)` returning primary and optional secondary visual slot/x for a logical byte.
    - `src/kit/ui/edit/field.byn`: add `public CaretAffinity affinity = .downstream` on `TextField`; update `place` (line 461), `visualStep` (line 490), and `press` (line 804) to set affinity from movement/hit side.
    - `src/kit/ui/control/field.byn` (`UiField.rects`, lines 67–71): emit primary and optional secondary `RectPrim` when `visualPositions` returns two distinct x coordinates.

- **R4 — Visual vs. logical arrow movement and paragraph edges.**
  - `moveLeft` / `moveRight` (and `AndModifySelection`) move visually through `CaretStops` (`src/kit/ui/edit/field.byn:490–518`).
  - `moveBackward` / `moveForward` (macOS `⌃B`/`⌃F`) move logically by grapheme cluster (`field.byn:385–388`).
  - At a paragraph edge:
    - In an LTR paragraph (`baseLevel == 0`), `moveLeft` at slot 0 crosses to the logical end of paragraph `i - 1`; `moveRight` at slot `count` crosses to the logical start of paragraph `i + 1`.
    - In an RTL paragraph (`baseLevel == 1`), `moveRight` at slot `count` (logical start) crosses to the logical end of paragraph `i - 1`; `moveLeft` at slot 0 (logical end) crosses to the logical start of paragraph `i + 1`.
  - When collapsing a single-line selection with `moveLeft` / `moveRight`, the caret lands on the visually leftmost / rightmost slot of the selection.
  - *Changes:*
    - `src/kit/ui/edit/field.byn`: update `visualStep` (lines 505–516) to check `layout.lineBaseLevel(i)` at visual edges so empty and mixed-direction paragraphs cross consistently.

- **R5 — Home/End and Cmd-Left/Cmd-Right in mixed text.**
  - `moveToBeginningOfLine` / `moveToEndOfLine` (Windows/GTK `Home`/`End`) and `moveToBeginningOfParagraph` / `moveToEndOfParagraph` (`⌃A`/`⌃E`) move to the **logical** start (`lineStart`) and **logical** end (`lineEnd`) of the paragraph, placing the caret at the visual start/end edge matching `baseLevel`.
  - `moveToLeftEndOfLine` / `moveToRightEndOfLine` (macOS `⌘←`/`⌘→`) move to the **visual** leftmost (`slot 0`) and **visual** rightmost (`slot count`) edges of the line, regardless of `baseLevel`.
  - *Changes:*
    - `src/kit/ui/edit/field.byn`: verify `visualEdge` (line 521) sets affinity for visual edges and `moveToBeginningOfLine`/`moveToEndOfLine` (lines 405–408) set affinity to match `baseLevel`.

### Unicode control characters (Phase 1 model, Phase 2 submenu)

- **R6 — The 14 Unicode control characters.**
  The kit defines a closed enum `BidiControl` with the 14 characters:
  `lrm` (U+200E), `rlm` (U+200F), `zwj` (U+200D), `zwnj` (U+200C), `zwsp` (U+200B), `lre` (U+202A), `rle` (U+202B), `lro` (U+202D), `rlo` (U+202E), `pdf` (U+202C), `lri` (U+2066), `rli` (U+2067), `fsi` (U+2068), `pdi` (U+2069).
  - **Insertion:** `TextField.insertControl(BidiControl)` inserts the UTF-8 scalar at `caret` (replacing any selection) as one undoable edit (not coalesced with adjacent typing).
  - **Display:** Invisible by default (zero advance). When selected, a zero-width control character still participates in the logical selection range; if a selection contains *only* zero-width characters, `UiField.rects` draws a minimum 2 pt highlight sliver so the selection is visible.
  - **Caret stops:** Each control character is a grapheme cluster boundary (except `ZWJ` when joined inside an emoji ZWJ sequence per UAX #29 GB11). Stepping across a standalone zero-width control character advances the logical byte by one cluster so the caret never gets stuck; Backspace/Delete removes exactly one control character per press.
  - *Changes:*
    - `src/kit/ui/edit/commands.byn`: add `BidiControl` enum and `insertBidiControl` helper/command.
    - `src/kit/ui/edit/field.byn`: add `insertControl(ref this, BidiControl)`.
    - `src/kit/ui/control/field.byn` (`UiField.rects`): enforce a minimum highlight width (2 pt) for non-empty selections whose visual cluster span has 0 width.

### Writing Direction commands (Phase 1 model, Phase 2 macOS menu)

- **R7 — Base and text writing direction commands.**
  Add six `EditCommand` variants matching AppKit's `NSResponder` selectors:
  - `makeBaseWritingDirectionNatural` — sets field/paragraph base direction to `auto`.
  - `makeBaseWritingDirectionLeftToRight` — sets base direction to `ltr`.
  - `makeBaseWritingDirectionRightToLeft` — sets base direction to `rtl`.
  - `makeTextWritingDirectionNatural` — if the selection is wrapped in `LRI`/`RLI`/`FSI`…`PDI`, strips the outer pair as one undoable edit; otherwise no-op.
  - `makeTextWritingDirectionLeftToRight` — wraps the selection in `LRI` (U+2066) + `PDI` (U+2069), or inserts `LRI`+`PDI` with caret between them if empty, as one undoable edit.
  - `makeTextWritingDirectionRightToLeft` — wraps the selection in `RLI` (U+2067) + `PDI` (U+2069), or inserts `RLI`+`PDI` with caret between them if empty, as one undoable edit.
  - *Changes:*
    - `src/kit/ui/edit/commands.byn`: add the six `EditCommand` variants.
    - `src/kit/ui/edit/field.byn`: handle all six in `run` (line 372).

### Phase 2 — Menus (blocked on M3 controls + Bayān FFI callbacks)

- **R8 — "Insert Unicode control character" context submenu.**
  Right-clicking (or pressing the context-menu key) in a field or area opens a context menu containing an "Insert Unicode Control Character" submenu listing all 14 `BidiControl` items with localized labels (`src/kit/locales/en.ftl`). Choosing an item calls `insertControl`.
  - *Depends on:* M3 context menu control (not yet built) and Bayān FFI callbacks for native menu tracking.
  - *Changes:* `src/kit/ui/control/ui.byn`, `src/kit/locales/en.ftl`, `src/kit/platform/macos/appkit.byn`.

- **R9 — macOS Edit > Writing Direction menu.**
  The macOS menu bar's `Edit > Writing Direction` submenu exposes Paragraph (Natural, Left to Right, Right to Left) and Selection (Natural, Left to Right, Right to Left) items, wired to `makeBaseWritingDirection*:` and `makeTextWritingDirection*:` on the focused field/area. Checkmarks reflect the active field direction.
  - *Depends on:* M3 menu bar control and Bayān FFI callbacks for `NSResponder` / `NSMenuItem` target-action dispatch.
  - *Changes:* `src/kit/platform/macos/appkit.byn`, `src/kit/ui/control/ui.byn`.

### Torture tests and `UiTest.live` coverage (Phase 1)

- **R10 — BiDi input torture suite.**
  Add headless and `UiTest.live` tests covering:
  1. Empty paragraphs and neutral-only paragraphs (`"123 !?."`) under `auto` with both LTR and RTL field defaults, and under explicit `ltr`/`rtl`.
  2. Numbers in Arabic text (`"العدد 123.45 هنا"` — W2/W4/W5/W7) with caret stepping, selection, and deletion across digit boundaries.
  3. Mirrored brackets and `Bidi_Paired_Bracket` rule N0 (`"مرحبا (test) عالم"`, nested `([{}])`).
  4. Isolates nested to `maxDepth` (125) and overflow (126+), verifying no panic and linear time.
  5. All 14 `BidiControl` characters: insert, step left/right, shift-select, delete backward/forward, undo/redo.
  6. Split caret at LTR/RTL run boundaries and `Home`/`End`/`⌘←`/`⌘→` in mixed paragraphs.
  - *Changes:* new `tests/bidi-input.test.byn` (unit + torture) and `tests/bidi-ui-live.test.byn` (`UiTest.live` fake-platform tests).

## Acceptance criteria
- **A1 (R1, R2):** In a `UiTest.live` multi-line area with `direction: auto` and English locale (`defaultRtl = false`), typing `"Hello\nمرحبا\n123"` resolves paragraph 0 as LTR (left-aligned), paragraph 1 as RTL (right-aligned), and paragraph 2 as LTR (left-aligned). Switching locale to Arabic (`defaultRtl = true`) flips paragraph 2 to RTL (right-aligned) while keeping paragraphs 0 and 1 unchanged.
- **A2 (R1):** Setting `setFieldDirection(field, to: .rtl)` forces an English paragraph `"Hello"` to resolve at `baseLevel == 1` and align to the right under `text-align: start`.
- **A3 (R3):** Placing the caret at the boundary between `"abc"` and `"ابج"` produces two distinct visual positions in `CaretStops.visualPositions`; `UiField.rects` emits two caret rectangles (primary and secondary).
- **A4 (R4, R5):** In `"abc ابج"` (LTR base) and `"ابج abc"` (RTL base), pressing `left`/`right` visits every visual slot and crosses paragraph edges in the direction of `baseLevel`; `Home`/`End` land on `lineStart`/`lineEnd`; `⌘←`/`⌘→` land on visual slot `0` and `count`.
- **A5 (R6):** Inserting each of the 14 `BidiControl` characters increases `content.bytes.length` by the scalar's UTF-8 length, allows stepping across it in one arrow press, draws a >= 2 pt selection rect when selected alone, and removes it cleanly with one `deleteBackward` or `undo`.
- **A6 (R7):** Running `makeTextWritingDirectionRightToLeft` on selected `"abc"` produces `"\u{2067}abc\u{2069}"` in one undo step; running `makeTextWritingDirectionNatural` on that selection restores `"abc"` in one undo step.
- **A7 (R10):** All torture cases (empty/neutral paragraphs, Arabic numbers, N0 brackets, 125/126-deep isolates, 14 controls) pass `bayan test` with zero panics and zero split grapheme clusters.
- **A8 (R8, R9 — Phase 2):** On macOS, right-clicking a field shows "Insert Unicode Control Character" with all 14 items, and `Edit > Writing Direction` updates paragraph direction and wraps selections via `NSResponder`.

## Open questions
1. **Per-paragraph vs. per-field base direction override:** On macOS `NSTextView`, `makeBaseWritingDirectionLeftToRight:` overrides the *current paragraph* in rich text, but the *entire field* in plain-text `NSTextField`. Phase 1 applies `makeBaseWritingDirection*` to the whole field/area (`FieldDirection`). Should multi-line plain-text areas store a per-paragraph override map, or stay per-field (with `RLI`/`LRI` for per-paragraph overrides in plain text)?
2. **Visible control-character glyphs:** Should Phase 1 include a `showBidiControls: bool` mode that renders visible badges (e.g., `LRM`, `RLI`) for the 14 characters, or defer visible glyphs until Midad's editor view?
3. **Zero-width cluster arrow-key UX:** Stepping through a standalone `LRM`/`RLM` takes one arrow press with no visible caret motion (only affinity/logical byte changes). Confirm whether this matches expected macOS/GTK behavior or if adjacent zero-width controls should be skipped on visual move and only stepped on logical move / delete.