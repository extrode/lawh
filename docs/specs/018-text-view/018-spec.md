# 018 — Text view
Status: draft (2026-12-18), revised after Neon's review (2026-12-18); nothing built
Created: 2026-12-18

Owner decision (2026-12-18): Lawh gets a **shared text view**. "We dogfood our own apps; pay the testing tax once.
What's in Lawh's domain, Lawh tests and delivers with confidence, so Midad and Dalil only test their own parts." The
owner hands the view to Midad only when Lawh's part is **fully** ready (the checklist below is the definition), not
partly. Neon's review (session report `docs/handoffs/2026-12-18-session-report.md`, addendum): "yes, but thin": Lawh
owns the viewport and everything that needs layout; the app owns the text and what it means, behind an
`ITextViewSource`. Plan `018-plan.md`, tasks `018-tasks.md`.

Inputs: research `docs/architecture/014-code-editor-research.md`, `016-best-code-editor.md` ("Layered architecture"),
`017-editor-intelligence.md` §5 ("What Lawh must provide"); benchmark `benchmarks/reports/2026-12-18-editor-r2.md`;
specs 002 (text layer), 006 (editing defaults), 009 (text field engine, draft), 011 (controls), 015 (bidi input,
draft), 017 (data grid); Midad at `41eeb3c` (`~/Developer/extrode.com/midad/src/`, read only).

## Problem
Lawh has two text editors that share nothing above `kit.ui.text`:
- **Lawh's own field** (`kit.ui.edit.TextField`, drawn by `UiField` in `src/kit/ui/control/field.byn`): a `string`
  document copied on each edit, undo by copies, a layout of every line, one caret, no viewport, marked text headless
  only (P8 step 1). Fine for a form field; spec 009 lists why it cannot grow.
- **Midad's window** (`midad/src/window/window.byn`, 2.9k lines, plus `src/display/` and `src/editor/row-cache.byn`):
  a fast viewport over a 200 MB rope with a row cache, visual bidi carets, wrap, multi-cursor painting, gutter and
  scroll bar, drawn straight on `kit.platform`. It is the best measured on speed and memory (r2), and it has the
  gaps that only a toolkit can close: VoiceOver gets an `AXTextArea` with an **empty value** (r2 `ax` row:
  `value_chars=0`), **no IME** reaches the document (r2 `ime` row; the host forwards no marked text), a 1 MB line
  takes 1.46 s and 321 MB, a fling drops 5 frames on ts-100k, and nothing in it can show highlighting, squiggles,
  ghost text, a completion popup or a hover card.

Every app that shows editable text needs the same viewport, IME and accessibility: Midad's editor, Dalil's rename
field, search box, preview and log panes, the grid's cell editor (spec 017 R21). Doing them once, in Lawh, tested
once, is the decision.

## Goals
- One text view engine in Lawh for a 20-byte search box and a 200 MB document: viewport, layout of visible lines,
  carets and selections, scrolling, IME, accessibility, bidi, hit testing, decorations, gutters and anchors.
- Midad's measured speed and memory kept (R36–R43), its correctness gaps closed (IME, AX, long lines, fling).
- A thin, stable contract: the app supplies text and decorations through two interfaces and gets events back; the
  view never learns what a token, a language or an undo step is.
- Everything Midad needs from Lawh for editor intelligence (017 §5) delivered as companions: completion popup,
  anchored popovers, fold gutter, highlighting hook.
- Lawh's `UiField` (field, area) and the grid's cell editor run on the same engine.

## Non-goals
- The buffer: piece table, rope, snapshots, line index, encodings, line endings, file I/O. The app's. (Spec 009's
  R3 `ITextBuffer` in Lawh is superseded for documents; Lawh ships only a small string source for its own fields,
  R30.)
- Undo and redo history, transactions, persistent undo. The app's (the view hands it what it needs, R9).
- Folding *policy* (what folds), syntax, semantic tokens, diagnostics, completion items, LSP, find and replace,
  multi-cursor *commands* (⌘D, ⌃⌘G, ⇧⌘L), indentation, comment toggles, keymaps beyond spec 006's catalogue. The
  app's, through `ITextViewSource`, `ITextDecorations` and events.
- Rich text (fonts or sizes changing inside a line); proportional fonts are supported, styles change color,
  weight, italics, underline and background only (R20).
- A multibuffer (excerpts of several buffers in one view): Midad's, over its own source (constitution keeps it out
  of the first versions anyway).
- GPU drawing and 120 Hz (Lawh 0.4.0); Linux and Windows hosts (their own phases, as spec 016).
- **Comparisons against rival editors.** Owner: those wait until features match. Every budget here is internal: Midad
  today, or a number we set.

## Who uses it
### Midad (first, and the reason)
- M1 As a Midad user I open a 200 MB file, scroll it with a trackpad fling without a dropped frame, and type with the
  same latency as today.
- M2 I type Japanese with Kotoeri and the committed text is in the saved file; the candidate window opens at the
  caret.
- M3 With VoiceOver I hear the line I am on, the character or word I move over, and the selection; I read the
  document line by line.
- M4 I place 904 carets and type; every caret edits, and one ⌘Z restores all of them (the app's undo, the view's
  selections).
- M5 I open a one-line 1 MB JSON file and scroll along the line and type in it without a stall.
- M6 I see syntax colors, red squiggles under errors, a lightbulb in the gutter, gray ghost text after the caret,
  inlay type hints, and fold chevrons; I fold a function and the lines below move up.
- M7 I type and a completion list opens under the caret; ↑↓ move in it, Return accepts, Esc closes, and my focus
  never leaves the editor. Hovering a name shows a card; typing `(` shows the signature above the caret.
- M8 I read Arabic and mixed lines with the caret moving as on macOS, in an RTL window the gutter on the right.
### Dalil
- D1 I rename a file in place in the grid (spec 017 R21–R23) or in the tree: the name without its extension is
  selected, Arabic and IME work, Esc cancels.
- D2 I type in the search box and the list narrows on each committed key; marked text does not filter until it is
  committed; VoiceOver announces a search field.
- D3 I open a log file in a preview pane: a read-only view with line numbers, find highlights and no caret blink
  cost.
### Lawh and others
- L1 Every Lawh text field and text area (spec 011 R6) is a text view in single-line or area mode, with the 006
  behaviors and the 015 bidi behaviors unchanged.
- L2 An app developer shows a large read-only text (a log, a diff side) with one interface and no copy of the text.

## The split (binding)
Rule (016): a piece is Lawh's if a second app would use it without knowing about code.

| Lawh owns (tested in Lawh) | The app owns (behind `ITextViewSource`, `ITextDecorations`, events) |
|---|---|
| Viewport: which lines and rows are visible, overscan, scroll anchor (line, row, offset) | The text: buffer, rope or piece table, snapshots, line index, encodings, line endings |
| Layout of visible lines: bidi (UAX #9), graphemes, shaping in chunks, tab stops, soft wrap, row cache across frames | Undo and redo; transactions; what an edit means (auto-indent, pairing, snippets) |
| Carets and selections: the live set (multiple carets, primary, affinity, goal x), mapping through changes, normalization | Commands beyond 006's catalogue: ⌘D, select all matches, split into lines, duplicate, move lines, comment, indent |
| The 006 catalogue's moves, selections and edit *requests* (typing, delete word, kill/yank), clicks, drags, ⌥-click to add a caret | Folds: which ranges fold and their state |
| Scrolling: wheel, trackpad with momentum (fling), scroll bars, autoscroll on drag, reveal with least scroll | Styling data: syntax and semantic spans, diagnostics, find matches, ghost text and inlay content |
| IME: marked text drawn at the carets, commit that reaches the source, candidate window at the caret | Language services: tree-sitter, LSP, word index, completion items, hover content, signatures |
| Accessibility: `AXTextArea` / `AXTextField` with a real value, ranges, line for index, bounds for range | Key bindings for its own commands (the view emits the rest as events) |
| Hit testing: point to caret stop (bidi, affinity, wrap, inlays), caret stop to rect | Clipboard formats beyond plain text |
| Drawing decorations: styles, highlights, squiggles, ghost text, inlay hints, fold placeholders | |
| Gutters: line numbers, marks, fold chevrons; the fold gutter's clicks as events | |
| Popover anchors: caret and range rects, flipped at edges, following scroll; completion popup; hover card | |

## Contract (API sketch)
Names are a sketch; the shapes are binding. Offsets are bytes of UTF-8 (the app's unit, Midad's rope); the view
converts to UTF-16 only at the AX and IME boundary, through the source. All calls on the UI thread.

```
/// The text a view shows. `view` lets one app object serve several views. Lines end at "\n"; a "\r\n" pair is
/// one break of two bytes (the source says so through `breakLength`). The view asks only for lines it lays out.
public interface ITextViewSource {
    u64  revision(NodeId view)                         // bumps on every change; the view compares, never diffs text
    i64  length(NodeId view)                            // bytes
    i64  lineCount(NodeId view)
    i64  lineStart(NodeId view, i64 line)               // O(log n) in the app's index
    i64  lineOf(NodeId view, i64 offset)
    i32  breakLength(NodeId view, i64 line)             // 0 (last line), 1 ("\n") or 2 ("\r\n")
    void read(NodeId view, i64 from, i64 until, ref List<u8> into)  // appends bytes; no string made (Bayān 0.5.6)
    /// AX and IME only. Optional: a source without UTF-16 sums answers `-1`, and the view counts with
    /// `Utf16Scan` (Lawh helper: a scan from the nearest cached (byte, unit) pair, fine up to 1 MB). A source over
    /// 1 MB must answer in O(log n) (Midad's rope already keeps UTF-16 sums per node, `rope.byn:1-27`).
    i64  utf16Of(NodeId view, i64 offset)
    i64  offsetOfUtf16(NodeId view, i64 units)
    bool editable(NodeId view)                          // false: read-only view (D3)
    /// The view asks for an edit; the app applies what it decides (it may change, merge or refuse it) and reports
    /// back with `ui.textChanged`, inside this call or later. `request.before` is the view's selections before it;
    /// `request.after` is only the view's *proposal* for after it (R9).
    void edit(NodeId view, ref TextEditRequest request)
}

public struct TextEdit { i64 start; i64 until; string text }       // replace [start, until) with text
public struct TextEditRequest {
    List<TextEdit> edits              // sorted, non-overlapping, one per caret for typing
    EditCause cause                   // .typing | .delete | .paste | .cut | .drop | .imeCommit | .kill | .yank | .transpose
    List<Selection> before
    List<Selection> after             // a proposal: what the view would show if the app applied `edits` unchanged
}
/// What changed, in the *old* text's coordinates: sorted by `start`, non-overlapping (`oldUntil` ≤ the next
/// `start`); a list of one for a single edit. The view refuses (panics in debug, ignores in release with a
/// diagnostic) a list that is unsorted or overlapping.
public struct TextChange { i64 start; i64 oldUntil; i64 newLength }
public struct Selection { i64 anchor; i64 head; Affinity affinity = .downstream; f64 goalX = -1.0 }

/// What the view draws on, under and between the text. All optional; asked per visible line range; cached per
/// `decorationRevision`, and shifted through text changes until the app answers again (R21).
public interface ITextDecorations {
    u64  decorationRevision(NodeId view)
    void styles(NodeId view, i64 from, i64 until, ref List<StyleSpan> into)     // syntax, semantic tokens
    void marks(NodeId view, i64 from, i64 until, ref List<TextMark> into)       // highlights, squiggles, ghost, inlays
    void gutter(NodeId view, i64 lineFrom, i64 lineUntil, ref List<GutterMark> into)
    void folds(NodeId view, ref List<FoldRange> into)                           // foldable and folded ranges (R27)
}
public struct StyleSpan { i64 start; i64 until; i32 look }        // look: ui.textLook(view, "keyword")
public struct TextMark  { i64 start; i64 until; MarkKind kind; i32 look; string text = "" }
// MarkKind: .highlight (background) | .squiggle (error/warning/info/hint by look) | .underline | .box |
//           .ghost (text drawn after `start`, not in the text) | .inlay (an inline box holding `text`)
public struct GutterMark { i64 line; i32 look; string glyph = ""; bool isAbove = false }   // diagnostics, breakpoints, diff bars
public struct FoldRange  { i64 start; i64 until; bool folded }       // lines: [start, until)
```

Building and changing (on `Ui`, like `list` and `grid`): `ui.textView(to:, mode: .document | .area | .singleLine,
source:, decorations:)`, `ui.textChanged(view, changes: List<TextChange>, after: List<Selection>?)` (`after` given sets the selections,
as undo does; null maps them, R9), `ui.decorationsChanged(view, from:, until:)`, `ui.setSelections(view, to:, primary:, reveal:)`,
`ui.selections(view)`, `ui.scrollTo(view, offset:, align: .nearest | .center | .top)`, `ui.textAnchor(view, at
offset) -> Rect?` (window points; null when not visible), `ui.rangeRects(view, from:, until:)`, `ui.textLook(view,
name) -> i32`, `ui.setWrap(view, on:)`, `ui.setGutter(view, numbers:, folds:, marks:)`,
`ui.popover(view, anchor:, content:, kind: .completion | .hover | .signature)` (R33–R35). The frame call is
`uiFrame(ref ui, to:, through: ref source)`, an overload as for `IRows` and `ICells`. A window that also holds lists or
grids draws them all with `uiFrame(ref ui, to:, from: ref source, as: ref decorations, through: ref rows, for: ref cells)`.

Events (`control` events, spec 011 R7a, `source` the view; edits are not events but `ITextViewSource.edit` calls):
`selection` (changed by the user), `command` (a key the view does not take: the app's commands, name
from the 006 table or the raw chord), `foldToggle` (x line), `gutterClick` (x line, y mark index), `hover` (x
offset, after the hover delay; −1 on leave), `contextMenu` (x offset), `scrolled` (x first visible line, y last),
`imeState` (composing or not, for the app's completion to pause), `inlayClick` (x offset), `completionAccept` (x
item), `submit` and `change` (`.singleLine`, R30, R32).

## Requirements
Each is checked by a test named in `018-tasks.md`, headless where it can be (UiTest, spec 014), natively where it
can't. Numbers are on the reference host: MacBook Pro M1 Max, macOS 26.6, 60 Hz, release build, warm; files from
`scripts/research/editor-bench/gen-files.sh` (ts-100k, ts-10m, log-10m, big-200m, one-line-1m), the window 1200 ×
800 pt, 15 pt text on 22 pt rows (Midad's `Look.editor`).

### Viewport and layout
- R1 **O(1) nodes.** A view is one node and a fixed set of parts: the text band (clips), its text and caret
  children, the gutter band, two scroll bars, and style probes. The node count does not depend on the line count (L044).
- R2 **Visible work only.** A frame reads, lays out, shapes and records only the lines in the viewport plus an
  overscan of 8 rows each side; the same script at 100 KB and 200 MB does the same work (L044). A frame with no
  input, no source or decoration change and no resize reads nothing and shapes nothing (L050).
- R3 **Line cache.** Laid-out lines are kept across frames keyed by their bytes, base direction, wrap width and font
  (Midad's `LaidRow`, `row-cache.byn`), bounded (LRU, 4× the viewport), and relocated, not redone, when an edit
  above moves them. An edit re-lays only the lines it touched.
- R4 **Scroll anchor.** The scroll position is a (line, row in line, pixel offset) anchor, as Midad's spec 013 R3:
  no index of every line's height is needed. Without wrap, rows are uniform and line → y is O(1). With wrap, the
  scroll bar uses an estimate (lines × average rows of laid-out lines) corrected as lines are laid out; an edit or
  a wrap change never moves the anchor line on screen.
- R4a **Logs.** `ui.textLog(to: parent, by: lines)` is a read-only, wrapping text view that keeps its own text: command
  or build output. `appendLog` and `appendLogLine` add at its end, in a look if given; past `lines` lines (10,000 by
  default) the oldest go. Selections and colours stay on their text, and however many appends a frame holds, the view
  is told once. The last line stays in view while it is in view: scrolling up stops that and the top line then
  stands still, scrolling back to the end resumes it. Any text view follows its end the same way with
  `ui.setFollowEnd(view, on: true)`. Escape codes are not read: the app picks looks.
- R5 **Soft wrap.** Optional per view (`setWrap`). Lines wrap at UAX #14 opportunities (`kit.ui.text.linebreak`)
  at the text width; a wrapped line's rows are laid out with the whole line's bidi levels (Midad's `wrapLine`); a
  resize re-wraps without reshaping (009 R9's two tiers). Lines over 64 KB wrap by chunks (R13).
- R5a **A line's shape** (asked by Midad, for Markdown). `ITextViewSource.shape(view, at: line)` gives a line's base
  direction (`.detect` as without it, `.ltr`, `.rtl`), the side it starts from apart from that, and the inset of its
  first row and of the rows it wraps to; an inset takes at most half the view's width from a wrapped row. Drawing,
  hit tests, moves, wrapping, scrolling sideways and accessibility boxes all use it. The source is asked when a line is
  laid, and again after `decorationsChanged` or a new `decorationRevision`; only lines whose answer changed are laid
  again, and a still frame asks nothing. An edit asks again for the lines it touched only: when it changes the shape
  of others (the first letter of a paragraph), the app says so with `decorationsChanged`. ← and → still follow the whole
  text's direction (decision 010).
  - **Isolates** (plan 025, L2). `ITextViewSource.isolates(view, at: line, to: ref found)`, asked with `shape` and
    giving none by default, lists parts of the line laid out by themselves, in source bytes: the line is laid as with LRI, RLI or FSI before each and PDI after it (UAX #9), and those characters taken out. The
    source, offsets, copy and what assistive apps read have nothing added. Isolates nest; of two that cross, the one
    starting later is ignored. Marked text typed inside one is part of it, at its edge is not. In a line laid by chunks an
    isolate is cut with it, one with no direction of its own finding it once, from its first 8 KB, and any edit of such a line that has isolates lays its visible chunks again.
- R6 **Tabs and controls.** Tab stops every `tabWidth` spaces from the row's start edge (Midad's tab cluster
  widths, R5 of its plan); a soft-wrapped row counts from its own start edge (left for LTR, right for RTL), not the
  line's, as NSTextView does (decision 014); control characters and invalid UTF-8 draw as a visible stand-in (Midad's `shapeable`:
  one byte → `?` or a control picture) without moving any offset.
- R7 **Fonts.** One family and size per view with fallback (Arabic, CJK, emoji) as Lawh labels; styles change
  weight and italics only when the family has them at the same advance width, or the line is re-laid (R20).
  The family, size and line height are the computed style of the view's `text` part (`textInput.textview::part(text)
  { font-family: ui-monospace; font-size: 12px; line-height: 1.5 }`); the default look gives the system font at
  15 px, line height 1.4667 (22 px rows). Rows are the line height rounded to whole points. The first name of the
  family list is used: `system-ui`, `sans-serif` and `-apple-system` are the system UI font, `ui-monospace` and
  `monospace` the system monospaced font (`NSFont.monospacedSystemFont` on macOS), any other name the family by name.
  The family reaches the platform through `ITextShaper.shape(…, at: size, for: family, …)` and
  `Platform.shapeRun(…, family:)`; the host keeps one font per family and size. A new font drops the line cache, so
  every visible line shapes again with it.

### Carets and selections
- R8 **Selection set.** The view holds the live selections: a list of `Selection`, a primary index, kept sorted,
  merged when they overlap or a bare caret touches one; two that only touch stay two, so "select all matches" of
  `ab` in `abab` replaces each (owner, 2026-12-23), every end on a grapheme boundary (L045). When
  selections merge, the primary is the merged selection that contains the old primary. One selection is the common
  case and costs nothing extra; 10 000 selections are supported.
- R9 **Changes.** `textChanged`'s changes are sorted and non-overlapping in old coordinates (`TextChange`). With
  `after`, the view takes it (undo, redo, the app's commands, an edit the app changed and wants placed). Without
  it, every selection end is mapped through the changes:
  - before a change: unchanged; after it (≥ `oldUntil`, with the insertion rule below): shifted by the change's
    `newLength − (oldUntil − start)`;
  - **at an insertion point** (an end equal to `start` of a change with `start == oldUntil`, or at `oldUntil` of a
    replacement): the caret whose own request edit the change covers moves **after** the inserted text; every
    other end stays **before** it. Why: only the typist's caret follows its text; a caret or anchor that merely sat
    there (another caret's anchor, a second view of the same source, the app's formatter or a reload) must not be
    dragged along. A change covers caret i's request edit when `start ≤ edit.start` and `edit.until ≤ oldUntil`;
    changes reported with no request pending cover no caret, so every end at their insertion point stays;
  - strictly inside a replaced range: the covered caret goes to `start + newLength`, any other end to `start`.
  `TextEditRequest.after` is only a proposal: when the app applies the edits unchanged, the mapping above gives
  exactly the proposal (tested); when it changes them (auto-indent, bracket pairing), the mapping places each
  caret after the app's text for its edit, and an app that wants another place passes `after` or calls
  `setSelections`. The app reads the result with `selections` after `textChanged`, never from the request. The
  view never edits text itself (L046).
- R10 **Moves.** The spec 006 catalogue's moves and selections (character, word by UAX #29, line, paragraph,
  document, page) for each OS convention, applied to every caret; up and down keep a goal x per caret in pixels
  (Midad's `moveVertical`); on a wrapped line Home and End go to the row's edges as the convention says,
  and ⌘⌫ deletes to the row's start. Bidi: the
  visual or logical walk as the convention says, with affinity and a split caret at run boundaries (spec 015 R's).
  An app runs any command itself with `uiTextCommand(ref ui, as:, for:, to:, through:)`, and finds an offset on screen
  with `ui.textBox(view, at:)`, or the offset of the letter at a point with `ui.textOffset(view, at:, by:)`.
- R10a **Pages.** Page Up and Page Down go by the rows shown: the rows of the band less one, each wrapped row and each
  blank one (R27a) counted, hidden lines (R27) not. A move that ends on a blank row ends on the line above it; one that
  would stay on its line for that goes to the next.
- R11 **Mouse.** Click places the primary caret; ⇧-click extends; double and triple click select word and line
  (spec 006 R3, R4); drag extends by the click's granularity with autoscroll past the edges; ⌥-click adds a caret,
  ⌥-drag adds a column selection (one selection per display row, from the stop nearest the press's x to the stop
  nearest the pointer's; a caret at the row's end where it is shorter) and ⌥⇧-drag makes one alone, replacing what was
  selected; both scroll past the edges and pass over a line too long to lay whole (64 KB); drag of a selection moves or copies it (`.drop` edit).
- R12 **Edits as requests.** Typing, paste, cut, delete and the 006 edit commands become one `TextEditRequest` per
  user action, one `TextEdit` per caret, with the selections before and the proposed after; the source applies
  it, or a changed version of it, and answers with `textChanged`. A refused edit (no `textChanged`) leaves
  everything as it was. A changed edit is tested: the app turns a typed Return into Return plus four spaces and a
  typed `(` into `()`, and the carets land after the spaces and (with the app's `after`) between the brackets, at
  every caret. Keys the view does not own go
  to the app as `command` events before the view's defaults, so the app can override any chord.

### Long lines and huge files
- R13 **Long lines.** A line is laid out in chunks of at most `shapeChunk` bytes cut at grapheme (and, where
  possible, word) boundaries, and only the chunks that intersect the viewport horizontally (plus one each side) are
  shaped (horizontal virtualization; Midad's paint culling, plan 013 scaling guard, moved into layout). Chunk
  x positions come from a **lazy** prefix sum: an unshaped chunk's width is estimated (its character count × the
  font's average advance, measured once per font and size), and replaced by its exact width when the chunk is
  shaped; the line's total and the horizontal scroll range are corrected then, keeping the shown chunk still on
  screen (the anchor is a chunk and an offset in it, as R4's is a line). So opening a 1 MB line shapes only what
  is visible (R41), never the whole line to sum its width. Bidi levels
  for a line over 64 KB are resolved per chunk with the paragraph level of the line's first strong character
  (documented deviation from UAX #9 for one paragraph over 64 KB; R13a in the plan). Caret stops, hit testing and
  word moves work across chunk edges.
- R14 **Huge files.** Nothing in the view is O(file): no line index, no copy, no per-line object outside the window.
  Opening a 200 MB source costs the view one `lineCount` and the visible lines.

### IME and text input
- R15 **Marked text.** `setMarkedText` shows the composition at every caret (VS Code's rule), underlined as the
  input method says (thick for the converted clause), with the IME's selection inside it; it lives in the view and
  is drawn as an inline insertion; it is **not** in the source until committed. `setMarkedText` with an empty
  string clears it with no edit. The view posts `imeState`.
- R16 **Commit reaches the source, once.** The rules, in this order:
  - `insertText:` with marked text present commits: one `TextEditRequest` with cause `.imeCommit` replacing each
    caret's selection by the inserted text (not the marked text: the input method may insert something else), and
    the marked text is **cleared in the same step**. `insertText:` with nothing marked is plain typing.
  - `unmarkText` commits the marked text **only if it is still non-empty**, then clears it. So `insertText:`
    followed at once by `unmarkText` (AppKit does this when focus moves during a commit) commits once.
  - Cancel (Esc, a click, focus loss, another view taking the keys) **clears** the marked text first and then
    calls the input context's `discardMarkedText`, so the `unmarkText` that `discardMarkedText` may trigger finds
    nothing to commit. No edit.
  For any IME sequence the source receives exactly the committed text, once (L047); this closes the r2 `ime` row
  ("marked kana shown, commit not saved").
- R17 **Candidate window.** `firstRectForCharacterRange` gives the primary caret's marked range rect in screen
  coordinates (R33's anchor), so the candidate window opens at the caret and follows it; `characterIndexForPoint`
  uses the view's hit test. Dead keys (⌥E E), the Character Viewer, dictation and Press-and-Hold accents all reach
  the source the same way.

### Accessibility
- R18 **Role and value.** A `.document` or `.area` view is an `AXTextArea`; `.singleLine` is an `AXTextField` (with
  `AXSearchField` subrole when the app says so, D2). AXValue is the mirrored text (R19), AXNumberOfCharacters
  the full UTF-16 length, AXSelectedTextRange the primary selection, AXSelectedTextRanges all of them,
  AXSelectedText, AXInsertionPointLineNumber, AXVisibleCharacterRange, AXEditable (`editable`), AXPlaceholderValue.
- R19 **Ranges, from a pushed mirror.** AppKit asks on the main thread, inside an `@exportC` IMP; on Bayān 0.5.6
  that IMP cannot reach the app's `Ui` or source (no module storage, no context pointer; see "AX and IME
  callbacks" in the plan). So the kit **pushes** an AX mirror for the focused view into the window's store (the
  NSMutableDictionary P8 uses; a typed 0.5.7 registry handler later), and the IMPs answer from it:
  - **Always exact:** AXNumberOfCharacters, the selections, AXInsertionPointLineNumber, AXVisibleCharacterRange,
    and every attribute for ranges inside the mirrored text.
  - **Mirrored text:** the whole text when the source is ≤ `axWholeLimit` (1 MB); above, the display rows of the
    viewport ± 2,000 rows, at most 1 MB, with its UTF-16 base, its row starts (UTF-16) and row rects. Pushed when
    the revision changes or the viewport leaves the middle half of the mirror; never per frame otherwise.
  - **Outside the mirror** (sources over 1 MB only): AXLineForIndex and AXRangeForLine are estimated from a
    sampled line table (UTF-16 start of every 1,024th source line, kept per revision by shifting through
    changes); AXStringForRange returns the mirrored part of the range (empty when none); AXBoundsForRange an
    estimated rect off screen; AXValue is the mirrored text. Each such answer also queues an `axMiss` event (range
    asked), and the next frame (≤ 1 frame) re-centers the mirror on it, so VoiceOver's next ask there is exact.
  - Lines are display rows (wrap included), as NSTextView. AXAttributedStringForRange is R19c's; AXRangeForPosition uses the pushed row rects; AXRangeForIndex is the grapheme; AXStyleRangeForIndex
    R19c's run.
  - Tested on a source over 16 MB (the generated 200 MB): the window, AXStringForRange and AXLineForIndex inside
    (exact) and outside (estimate within the sample interval, then exact after the `axMiss` frame).
  Exact answers everywhere wait for a Bayān way to lend the loop's state to a callback ("Midad fully ready"
  item 18, T20c); what VoiceOver loses until then is listed in the plan.
- R19c **Text attributes** (asked by Midad). While an assistive app is on, the view pushes how the laid lines are drawn:
  the text and background colour and the underline of each run of the app's styles, highlights, line backgrounds,
  underlines and squiggles (`PlatformAxStyle`), and the plain text's colours. Sent only when a run changed.
  AXAttributedStringForRange carries them as AXForegroundColor, AXBackgroundColor and AXUnderline;
  AXStyleRangeForIndex is the run at the index. Off screen, text counts as plain: the view asks the app for no more
  than it draws (L050). A squiggle is not reported as a misspelling, and fonts, bold and boxes are not reported.
- R19a **Notes.** AXValueChanged after each applied change, AXSelectedTextChanged after each selection change
  (with the AXTextStateChangeType and the selection direction and granularity keys VoiceOver uses to speak
  "word", "line"), focus changes; at most one of each per frame.
- R19b **Checked against TextEdit by a person** (hands-on): VoiceOver reads the line, the character and word moved
  over, and the selection, on the bidi and emoji files.

### Decorations
- R20 **Styles.** `StyleSpan`s map to looks from Lawh CSS: `textview::part(token-<name>)`, with dotted capture
  names (tree-sitter's `function.method`) as hyphenated parts that fall back by prefix (`token-function-method` →
  `token-function`). A look sets color, background, font-weight, font-style, text-decoration. Resolved once per
  look and theme, never per span. Light and dark from the sheet.
- R21 **Highlighting hook.** The view asks `styles` only for laid-out lines, caches them per line with
  `decorationRevision`, and between a text change and the app's next answer shifts the old spans through the
  change (inserted text takes the style of the span it extends, Zed's interpolation), so colors never flash.
  `decorationsChanged(from:, until:)` re-asks exactly the visible lines in that range. Recoloring every visible
  line costs ≤ 1 ms of frame work.
- R22 **Marks.** Highlights (find matches, selected-word occurrences, brackets) as background rects under the
  selection; squiggles as a wavy underline by look (error, warning, info, hint); underline and box; drawn for
  visible lines only. 460k find matches in a 200 MB file cost the view only the visible ones (`marks` is asked per
  range).
- R22a **Whole lines** (asked by Midad). A `.line` mark fills every row of the lines it touches with its look's background,
  from edge to edge, empty lines too: over the current line's tint, under highlights and the selection. The line keeps
  it through edits until the app answers.
- R23 **Ghost text.** A `.ghost` mark draws its text after `start` in the ghost look, laid out as part of the row
  (it pushes the rest of the line), not selectable, not in AXValue, copy or the source, skipped by caret moves
  (L048). It may hold line breaks: the extra lines are drawn as rows of the caret's line and move the lines below.
  A caret at its offset stands before it.
- R24 **Inlay hints.** An `.inlay` mark is an inline box holding `text` in the inlay look, with padding, at an
  offset; same rules as ghost text for AX, copy and carets (L048); a click on it posts `inlayClick` (x offset, y the mark's `id`). Hit testing maps a point on an inlay to the nearer side.
- R24a **Hidden bytes** (asked by Midad). A `.hidden` mark's bytes are not drawn and take no room: the line is laid, its
  bidi levels resolved and its rows wrapped as if they were not in it. Copy, edits, the selection and AX see them (L048,
  L052). A caret move passes them in one step; Backspace and Delete, by letter or by
  word, delete the visible neighbor and leave the range; one inside what is deleted goes whole, never in part. When the marks
  of a line they touch are not known (it is out of view), the view asks for them in the next frame, posts the key and those
  after it again, and deletes then: only in a view that was given a
  hidden mark before or whose app says it hides text (`ITextDecorations.hidesText`); in any other a delete never waits. The app shows them
  on the caret's line by leaving the mark out and calling `decorationsChanged`. A line over 64 KB shows its
  bytes, and draws no ghost or inlay.
- R25 **Selection, caret, current line.** Selection fill (focused and unfocused colors), caret (width, color,
  blink at the system rate, solid while typing, spec 006 R9), current-line tint. The carets are **their own part
  node** (`caret`, child of the text band), so a blink changes only that node's paint: it damages only the caret
  rects and calls `read`, `styles` and `marks` zero times (L050; tested with the counting source and
  `LAWH_DAMAGE_CHECK`). The blink is a tick the kit asks for (P8 step 4's timer), so an unfocused or still view
  uses no CPU.

### Gutters and folds
- R26 **Gutter.** On the start side (right in RTL): line numbers (width by digits, Midad's rule), the app's
  `GutterMark`s, the fold column. Clicks post `gutterClick`; a click on a number selects the line (drag selects
  lines).
  A `GutterMark` (`ITextDecorations.gutter`, asked by Midad) is a bar in its look's color, 3 points wide at
  the gutter's outer edge (before the numbers, as Zed has them), over every row of its line; with `isAbove` a wedge at the line's top edge, for lines removed there. At the
  text's end the lines asked for include one past the last, whose mark is a wedge under the last line. Marks are asked
  as styles are (R21), only while the gutter shows, and keep to their line through edits until the app answers. The
  default sheet has the looks `added`, `changed` and `removed`. A mark's `glyph` and the fold column are not drawn yet.
  Line numbers are a view option, off by default: `ui.setLineNumbers(view, on: true)` (`ui.hasLineNumbers`,
  `ui.gutterWidth`). The gutter is the `gutter` part, at the start edge (mirrored in an RTL view); its width is the
  digits of the last line's number (at least two) in cells as wide as the font's widest digit, plus the part's
  `padding-inline` (8 points each side in the look; a sheet may set it). The current line's tint runs across the whole
  view: the gutter, the text and the margin after it. Each logical line's number is drawn on its first wrapped row, flush to the gutter's inner edge less the
  padding, only for the lines in the window, in the gutter part's `color` (the look: `--text-secondary`, the
  secondary label colour). The digits are shaped once per font.
  A press in the gutter (button 0) focuses the view, selects the line under it with its break (Xcode, VS Code), and
  posts `gutterClick` (x the 0-based line; `shift`, `alt`, `cmd`, `ctrl`, `clicks` as the press's). A drag from there
  selects by lines whatever the pointer's x (the anchor stays on the pressed line's far edge); ⇧-click extends from the
  primary selection's anchor line. While focused, a line holding a caret has its number in the text's colour; the tint
  goes when the view loses focus (Xcode's unfocused behaviour not checked).
  App marks without a decorations source: `ui.setLineMarks(view, to: List<LineMark>)` (`LineMark { line, kind:
  .info | .warning | .error | .breakpoint, color, tooltip }`, replacing the last list; `ui.lineMarks` reads them back
  with their current lines). A dot of 6 points centred in the start padding (info blue, warning yellow, error red), or
  a breakpoint tag (gutter width less 1 point each side, radius 3) behind the number, which turns white; `color` with
  alpha above 0 replaces the kind's. The view keeps a mark at its line's start offset and moves it through each
  `textChanged`: text inserted at or before the start moves it, a removal that swallows the start lands it where the
  removal began. Marks and no numbers: a 16-point gutter. `tooltip` is stored, not shown yet.
  `ui.setFont(view, family:, size:)` sets the font from code over the `text` part's style ("" and 0 keep the style's).
- R27 **Folds.** `ui.setFolding(view, on: true)` asks the app for its ranges (`ITextDecorations.folds`: lines
  `[start, until)`, folded or not), once and again after `ui.foldsChanged(view)`, a new `decorationRevision` or a text the
  app did not describe; in between the view moves them with the edits. The gutter gets a 14-point column after the numbers
  with a chevron by each range's first line: down when open, to the text's side when folded; always shown. A press on it
  posts `foldToggle` (`x` the line, 0-based); the app changes its state and calls `ui.foldsChanged`. A folded range's
  lines after the first are not drawn and take no room. Its first line ends in a placeholder box (`…`) that posts
  `foldToggle` too. Folds nest: a folded one hides those inside it.
  - Carets, clicks and page moves pass the hidden lines; a caret the app puts inside a fold stands on the box. A selection
    over a fold holds, copies and replaces its text; a deletion from beside it takes the line break, not the hidden lines.
  - Everything the app sees counts the text's own lines: gutter numbers and marks, `gutterClick`, `scrolled`,
    `ui.textAnchorOf`. AXValue is the whole text; a hidden row's box is the end of the row it is folded behind.
  - Folding keeps the line at the top in place, or its fold's first line. Line ↔ row is O(log folds), nothing else read.
  - Not done: a fold column shown on hover only, a caret move or find that opens a fold by itself (the app's to do).

- R27a **Blank rows.** `ui.setGaps(view, to: gaps)` puts `rows` blank rows under line `after` (`-1`: above the first), for
  texts side by side. Drawn empty: no number, no mark, no selection fill, no caret; a press on one is a press on the line
  above it. They count in the scroll range, reveals and `ui.scrollOffset`, not in the text, copies or AXValue. The view
  keeps each under its line through edits; gaps opening above the top line don't move it. In a folded range they are
  hidden; under its last line they show. A line's gap is rows after its own (`TextScrollAnchor.row`); those above the
  text are negative rows of line 0. Lookups are O(log gaps).
- R27b **Blocks** (asked by Midad 2026-12-27). `ui.setTextBlocks(view, to: blocks)` puts an app's node, such as an image,
  under line `after` (`-1`: above the first). The view moves the node into its band, which clips it; the block is as wide
  as the band, moves with its line and takes the whole rows that hold its height, blank as R27a's: after a line's ghost
  rows, before its `setGaps` rows. A control in it takes presses; on an image a press is one on the line above, and the
  wheel scrolls the text unless what is under it scrolls itself, a text view included. A block stays at the band's width
  and place when long lines scroll sideways. Only blocks in view are in the layout and the accessibility tree. Tab reaches
  controls in the others too and scrolls them in; so does typing in one that was scrolled away, where Return or Space on a
  button only shows it. A fold that hides the focus gives it to the view. The nodes stay the app's:
  one left out of the next list is hidden, one the app removes closes its block, and removing the view removes them.

### Scrolling
- R28 **Scroll input.** Wheel (line deltas), trackpad (precise deltas) with the OS's momentum phase forwarded by
  the host (new: `PlatformEvent` scroll phase and momentum phase), rubber-banding at the ends as NSScrollView,
  horizontal scroll for unwrapped lines, scroll bars that drag and page. Scroll is damage by band; the gutter
  scrolls with the text.
- R28a **Damage.** What changed is found by comparing the view's paint with the last frame's, row strip by row strip
  (`Renderer.setCompared`), whatever caused it: a caret move repaints the lines it left and reached, a letter its line. The
  frame equals a whole redraw (L043).
- R29 **Reveal.** After a user edit or move the primary caret is revealed with the least scroll (and a margin of
  3 rows, the convention's); a copy-only chord does not scroll (Midad's `copiesOnly`); `scrollTo` for the app.

### Single-line, area, and Lawh's fields
- R30 **Modes.** `.singleLine`: one line, no wrap, horizontal scroll to the caret, Return posts `submit` (or the
  app's command), no gutter; `.area`: wrap on, no gutter by default; `.document`: everything. One engine; modes are
  defaults, not code paths.
- R31 **`StringTextSource`.** Lawh ships one source for its own controls: a `string`-backed text with spec 006's
  undo (typing coalesces), used by `UiField` for fields and areas, by Dalil's rename field and search box, and by
  the grid editor. `TextField`'s editing logic moves into the view (moves, requests) and this source (text, undo);
  every existing `TextField`, `UiField`, spec 006 and spec 015 test passes unchanged through `UiField` (the facade
  stays). Its size ceiling is the area's (1 MB); larger texts want an app source.
- R32 **Field users.** Dalil's rename: `setSelections` to the name without its extension on begin, Esc cancels
  (the app reverts), commit on Return or focus loss. Search box: AXSearchField, a `change` event per committed
  edit, none while composing (R15), a clear button part. The grid's editor (spec 017 R21–R23) moves from `UiField`
  to a `.singleLine` view with the same API through `UiField`; 017's tests are its acceptance.

### Popovers and completion (companions, see "Companion pieces")
- R33 **Anchors.** `textAnchor(view, at)` and `rangeRects` give window rects from the view's layout; a popover
  anchored to an offset is placed below (or above when it does not fit) the anchor rect, flipped and shifted at
  the window and screen edges, moved with every scroll and edit in the same frame, and hidden while the anchor is
  out of view. Built on the overlay facility (spec 011 R10, `overlay.byn`) with a new anchor kind: a text range
  instead of a node's border box.
- R34 **Completion popup.** An overlay holding a virtualized list (spec 011 R8) with an icon per kind, the label
  with matched characters highlighted, a detail line and an optional side pane; at most 12 rows tall. It never
  takes focus: while open, the view routes ↑ ↓ PageUp PageDown Home End Tab Return Esc to it, and only those; all
  other keys edit the text and the app updates the list. Accept posts `completionAccept` (x item); the app
  applies the edit. Opening is ≤ 1 frame after the app's items; AX: an `AXList` the view's element points to,
  with the selected item announced (AXSelectedChildren on the list).
- R35 **Hover card and signature help.** A `.hover` popover opens at the hovered range after the system delay and
  closes when the pointer leaves the range and the card; a `.signature` popover sits above the caret line and
  follows the caret; both hold any Lawh content (labels with styles, R20's looks), scroll when tall, and do not
  take focus (⌥F1-style focus into them is the app's command).

### Performance (internal budgets; Midad's numbers kept)
All screen numbers by the r2 probes (`r2-act.sh`, `actprobe`): key posted to the display time of the frame that
shows it, 60 Hz, 20 keys, warm. Headless numbers by `tools/budget` over a fake source with the same text.
- R36 **Typing, end to end.** In a Midad build on the view, typing p50 ≤ 32.8 ms and p95 ≤ 40.1 ms on ts-100k and
  big-200m (Midad today: 32.8 / 38.5 and 32.8 / 40.1 ms), ts-10m p50 ≤ 32.6 ms.
- R37 **Typing, the view's part.** From the key event to the recorded frame, the view's work (request, change,
  re-layout of the edited line, paint) ≤ 3.5 ms p95 headless (Midad's key budget, 016 M2), the same at 100 KB and
  200 MB; ≤ 3.5 ms with wrap on in a wrapped paragraph.
- R38 **Find highlights.** Showing 460k matches' visible part after the app's find: the view's work ≤ 1 ms, so
  Midad's find to frame stays 26.8–30.3 ms on big-200m.
- R39 **Many carets.** 904 carets + one key: view work ≤ 8 ms headless; end to end ≤ 66.7 ms (Midad today).
  10 000 carets: view work ≤ 50 ms.
- R40 **Scrolling.** 0 dropped frames on the r2 fling (1.5 s at 120 Hz × 40 px, then momentum) and scrollbar drag
  on ts-100k, log-10m and big-200m, wrap off and on (Midad today: fling 5 and 2 dropped); frame work ≤ 8 ms p99
  when every visible row is new.
- R41 **Long line.** one-line-1m.json: open to settled ≤ 700 ms and footprint ≤ 160 MB in Midad on the view
  (Midad today: 1.46 s, 321 MB); a key on that line ≤ 3.5 ms view work; a horizontal fling along it drops 0
  frames; a 10 MB line opens and does not grow the view's memory past 64 MB.
- R42 **Memory.** The view's own memory (line cache, decorations cache, selections, AX buffer, parts) ≤ 8 MB at
  1200 × 800 pt, the same at 100 KB and 200 MB (10 000 carets aside: 40 bytes each). Midad's memory-edit (2 min)
  stays ≤ +3 MB (19 → 22 MB today); flat over a 10-minute edit-and-fling loop once Bayān frees strings (0.5.7).
- R43 **Open and idle.** First frame of a 200 MB file: the view adds ≤ 10 ms to Midad's 368 ms window; idle
  uses 0% CPU except the caret blink (two damage rects a second, L050).

## Laws (proposed, for `docs/laws/`)
Created as `status: proposed`; the owner enacts them. Numbers follow 017's L034–L043.

| Id | Title | Statement (short) | Proof sketch |
|---|---|---|---|
| L044 | Text view work is bounded by the viewport | For any length n and scroll or edit script, nodes, bytes read, lines laid out, glyphs shaped and AX elements per frame are ≤ visible rows × row width + a constant, equal for n = 100 KB and n = 200 MB (extends L025, L034) | counting fake source, UiTest |
| L045 | Selections stay valid | After any input, `textChanged` and `setSelections`, every selection end is in [0, length] on a grapheme boundary, the set is sorted and non-overlapping, a primary exists (L038's sibling) | fuzz, reference model |
| L046 | The view never edits | The source's text changes only through `ITextViewSource.edit` calls the app applied; the view's shown text equals the source's text at its revision plus marked text, ghost text and inlays | fuzz with a recording source |
| L047 | IME commits reach the source once | For every sequence of marked, unmark, insert, cancel and focus events, the source receives exactly the committed strings, each once, at the carets; marked text never reaches it; `insertText:` then `unmarkText` at once commits once | generated IME scripts, headless `marked` events, the insert-then-unmark case named |
| L048 | Decorations never change the text | With any decorations (ghost, inlays, folds, styles), AXValue, copy, caret offsets after any moves, and the source equal the same view with none | property test |
| L049 | Hit test inverts caret geometry | For every caret stop on a laid-out row (bidi, wrap, chunks, inlays), hit-testing the middle of its caret rect returns that stop | property test over the torture corpus (spec 008) |
| L050 | A still view asks nothing | A frame with no input, no change and no resize calls `read`, `styles` and `marks` zero times and shapes nothing; a blink damages only caret rects | counting fake |
| L051 | A scrolled view equals a fresh view | After any script, the view's frame equals a view built fresh at the same anchor, selections and decorations (L001 for the line cache) | snapshot compare, random scripts |
| L052 | AX text agrees with the source | AXNumberOfCharacters = UTF-16 length; AXStringForRange(r) = the source at r; AXRangeForLine(AXLineForIndex(i)) contains i; AXSelectedTextRanges = the selections in UTF-16 | AX dump vs fake |
| L053 | An RTL view mirrors the LTR view | With `dir=rtl` the gutter, scroll bar and popover placement mirror (extends L007); line content keeps its own bidi | rect dump compare |

## Companion pieces Midad needs
Each is a requirement above and its own tasks below, not a separate spec, except where noted.

| Piece | Where | Needs |
|---|---|---|
| Completion popup (focus stays in the editor) | R34, T22 | overlay facility; list (011 R8); styled labels |
| Anchored popovers: hover card, signature help, rename field, IME candidate | R33, R35, R17, T21, T23 | R33 anchor kind |
| Fold gutter and placeholders | R27, T17 | decorations, inline boxes |
| Highlighting hook (the app supplies spans) | R20, R21, T15 | style probes, CSS parts |
| Ghost text and inlay hints | R23, R24, T16 | inline boxes in layout (session report §6 step 8, done here for text views only) |
| Fuzzy matcher shared by palette and completion | the palette's spec, later (016 M6) | — |
| Command registry and keymap with context predicates | the palette's spec, later | — |
| `SumTree` (`kit.sumtree`) | its own spec, later; not needed by R1–R43 (R4 avoids a height index) | — |
| Child-process wake for LSP | Bayān ask; Lawh fallback: 8 ms `wakeIn` while a request is out (017 §3.3) | — |

## Midad fully ready (definition of "ready")
The owner hands the view to Midad when every **Lawh** and **Bayān** line is done and verified; **Midad** lines are
Midad's work after the handoff and are listed so nothing falls between the repos.

| # | Item | Owner | Proof |
|---|---|---|---|
| 1 | `ITextViewSource`, `ITextDecorations`, `TextChange`, `ui.textView` and the events | Lawh | T3, T12a |
| 2 | Viewport, line cache, scroll anchor, overscan (R1–R4) | Lawh | L044, L051 |
| 3 | Soft wrap, tabs, controls, fonts (R5–R7) | Lawh | T8 goldens |
| 4 | Multi-caret selection set, mapping with the insertion bias, primary on merge, 006 moves, mouse, edit requests, an app-changed edit (R8–R12) | Lawh | L045, L046, T6, T7 |
| 5 | Long lines by chunks with lazy widths, huge files (R13, R14) | Lawh | R41 headless, L044, T9 |
| 6 | IME: marked text, commit once, candidate window (R15–R17) | Lawh | L047, T10, T19 screen |
| 7 | AX: text area, value, ranges and line for index from the pushed mirror, notes (R18–R19b) | Lawh | L052, T20a, T20b screen + VoiceOver hands-on |
| 8 | Styles and highlighting hook (R20, R21) | Lawh | T15 |
| 9 | Highlights, squiggles, ghost text, inlay hints (R22–R24) | Lawh | L048 |
| 10 | Selection, caret node, current line (R25) | Lawh | T11 blink test, goldens |
| 11 | Gutter and fold gutter (R26, R27) | Lawh | T14, T17 |
| 12 | Scroll with momentum phases from the host, rubber band, scroll bars (R28, R29) | Lawh | T13, T18 screen |
| 13 | Popover anchors, completion popup, hover and signature (R33–R35) | Lawh | T21–T23 |
| 14 | `UiField` on the view, `StringTextSource`, all 006/015 tests green (R30, R31) | Lawh | T24 |
| 15 | Dalil rename field, search box, grid editor on the view (R32) | Lawh | T25 |
| 16 | Renderer prerequisites, shared with 017: damage rects (017 T10a), contained fast path and batched runs (017 T10b), present without per-run lists (`present.byn:164-180`), no copy of unchanged primitives (`recorder.byn:381-413`) | Lawh | T2b; L043; `grid_record_us`, `grid_present_us` |
| 17 | P8 step 4: zero idle, the tick timer (caret blink, R25, R43's 0% idle) | Lawh | T2c; idle CPU in T27 |
| 18 | P8 steps 5–7: `LawhInputView` with NSTextInputClient, `firstRect…`/`attributedSubstring…`, AX answers from the window store | Lawh | T19, T20b |
| 19 | Platform clipboard for large text (a copy of 200 MB without a Bayān `string` per copy) and drag and drop between apps (NSDraggingSource and destination, R11, R12); in-view drag needs neither | Lawh | T12c |
| 20 | Budgets R36–R43 met in the Midad-shaped demo, then in Midad's build | Lawh (demo), Midad (its build) | T26, T27 screen |
| 21 | Laws L044–L053 enacted and proven | Lawh (owner enacts) | `laws-check.js --run` |
| 22 | `@exportC` IMPs with `c_void*?` parameters (NULL `actualRange`): P8 dependency 1. Shipped in Bayān 0.5.3 (`CHANGELOG.md` 0.5.3, Q1369); confirmed on 0.5.6 by T2 | Bayān (done) | `tools/native/exportc-nullable-probe.byn` checks, builds and answers NULL |
| 23 | **Lend the loop's state to a callback**: a scoped registration that gives an IMP `ref` access to a value on the stack below the AppKit call that runs it (`nextEventMatchingMask…`, `sendEvent:`), so AX and IME answers come from the source, exact everywhere. 0.5.7's registry (`Callbacks.reserve`, an owned handler) is not enough: the handler cannot borrow the app's `Ui` | Bayān | blocks T20c only (exact AX outside the mirror); not T20b |
| 24 | Runtime strings and lists freed (0.5.7 / 0.5.8) | Bayān | R42 flat over 10 min |
| 25 | Wake the UI loop when a child's pipe has data (LSP) | Bayān (Lawh fallback: 8 ms polling while a request is out) | LSP diagnostics stream with no dropped frame |
| 26 | Vendored C sources in a package, or `@link` to a prebuilt lib confirmed (tree-sitter and grammars) | Bayān | Midad's tree-sitter spike builds |
| 27 | A blocking C call off the UI fiber (tree-sitter parse of a large file) | Bayān | parse of 10 MB does not block a frame |
| 28 | Midad's window on `Ui` and `ui.textView`; its rope as `ITextViewSource`; its undo stores `before` and the selections it reads after `textChanged` | Midad | Midad's suite |
| 29 | `utf16Of` and `offsetOfUtf16` in O(log n): Midad's rope already sums UTF-16 per node (`rope.byn:1-27`); pieces not yet counted (`chunkUtf16` −1, `measureUtf16`) are counted on first ask, so a 200 MB file costs one pass once, never per query | Midad (verify) | Midad test: 10k AX-style queries on big-200m ≤ 10 ms |
| 30 | Midad's commands (⌘D, ⌃⌘G, ⇧⌘L, lines, comment, find) over `selections` / `setSelections` | Midad | Midad's suite |
| 31 | Tree-sitter, folds, word index, LSP, completion items as decorations and popovers | Midad | 017 I1–I6 |
| 32 | Midad's Lawh pin moved to the release that holds items 1–21 | Midad | board line |

"Ready" is every Lawh and Bayān line (1–27) done and verified, with one interim the owner may accept: until item
23 lands, the AX mirror answers out-of-mirror requests on files over 1 MB approximately for one frame (plan "AX
and IME callbacks" lists what VoiceOver loses); the owner decides after hands-on item 2 whether 23 gates the
handoff. Items 25–27 serve Midad's own features (LSP, tree-sitter) rather than the view; they stay in the gate
because the owner's definition includes the Bayān asks.

## Hands-on
Every screen task ends with a person at the machine (AGENTS.md "Numbers inform, people decide"), notes in the
report:
1. Type in English, Arabic and Japanese (Kotoeri, Pinyin) and with dead keys; check the candidate window sits at
   the caret; save and read the file.
2. VoiceOver on: move by character, word and line, select, read all; compare with TextEdit on the same file.
3. Fling and drag big-200m and the 1 MB line; wrap on and off; RTL window.
4. Completion, hover, signature and fold in the demo: focus stays in the text; Esc closes only the popup.
5. Dalil's rename and search box in the gallery: IME, Esc, Return, VoiceOver.

## Open questions
- **AX outside the mirror** (R19): for sources over 1 MB, AXValue is the mirrored text (NSTextView would give all
  200 MB, 400 MB of UTF-16) and out-of-mirror answers are estimates for one frame. The owner judges it with
  VoiceOver in hands-on item 2 and decides whether Bayān item 23 becomes a gate.
- **Who owns selections in undo.** The view gives `before`/`after` with each request and takes `after` back on undo;
  Midad's `Buffer` keeps its own selection log today (`buffer.byn` `EditRecord`). Midad mirrors the view's set; if
  that proves awkward, the view can ask the source for selections instead (a second interface, not planned).
- **Bidi of a line over 64 KB** (R13): per-chunk resolution with the line's level is a deviation from UAX #9;
  checked by eye against TextEdit in hands-on 3.
- **Spec 009** stays a draft: its R1 and R3 (buffer in Lawh) are superseded by this spec's split; its layout
  requirements (R8, R9, R13 affinity) are taken here. Proposed: mark 009 "superseded by 018" once 018 is approved.
- **Midad on `Ui`.** Midad draws on `kit.platform` today, not through `Ui`. The view needs `Ui` (AX publisher,
  overlays, CSS). Midad's status bar, find prompt and tabs become Lawh controls in the same move; Midad's estimate.
