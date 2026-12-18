# 018 plan — Text view
Spec `018-spec.md`, tasks `018-tasks.md`. Inputs: Midad at `41eeb3c` (read only), Lawh `kit.ui.text`,
`kit.ui.edit`, `src/kit/ui/control/field.byn`, spec 017's plan (bands, damage rects, contained fast path, AX
publisher), P8 plan `docs/plans/2026-12-11-006-callback-backend.md`.

## What Midad built that Lawh now owns
Read from Midad's source; each piece is re-written in Lawh against `ITextViewSource`, with Midad's tests as the
model for Lawh's (Midad's own copies retire when Midad moves, checklist item 23).

| Midad today | What it does | Lawh home |
|---|---|---|
| `src/display/layout.byn` (`RowLayout`, `Cluster`, `CaretStop`, `Affinity`, `RowHit`) | One row: clusters in visual order with x, runs, caret slots, the stop on each side | `textview-layout.byn`, merged with `kit.ui.text.CaretLayout` / `CaretStops` (`text/caret.byn`), which Midad duplicates |
| `src/display/caret.byn` (`moveVisual`, goal x) | Visual caret moves on a row | `textview-caret.byn`, under the 006 conventions (visual or logical per OS) |
| `src/editor/row-cache.byn` (`LaidRow`, `moveTo`, wrapped `rows`, LRU stamp) | Row layouts kept across keys and frames, keyed by bytes and base direction; relocated when an edit above moves them | `textview-cache.byn` (R3) |
| `window.byn` `View` (`scrollY`, `pending`, `topRow`, `scrollX`, `goalX`, `follow`, `extentLo/Hi`) | Scroll state with a (line, row) anchor and sideways scroll to the caret | `UiTextView` state (R4, R29) |
| `window.byn` `ShapedRow`, `matches` | Shaped runs kept per row while bytes and runs match | the line cache's shaped tier (R3) |
| `window.byn` `RowPixels.hit`, `measureLine`, `RowMeasure` | Pixel x per cluster from shaped advances, hit test, one measurement per row per frame | `textview-layout.byn` hit test (L049) |
| `window.byn` `wrapLine` use, `RowSpot`, `rowsBelow`, `caretRow`, 64 KB no-wrap guard | Soft wrap with the whole line's levels; display-row walking; caret's row by affinity | `textview-wrap.byn` (R5); the 64 KB guard becomes chunked wrap (R13) |
| `window.byn` tab clusters (`tabStop`, ulp-tolerant stops) | Tab widths to the next stop from the start edge | layout (R6) |
| `window.byn` `shapeable` | Invalid UTF-8 shown as `?` with offsets kept | layout (R6) |
| `window.byn` `paintRow` cluster culling (plan 013 scaling guard) | Draw calls bounded by the window width, not the line | chunked horizontal layout (R13), stronger: also bounds shaping |
| `window.byn` gutter digits, caret-line tint, match fills, thumb | Look of an editor | gutter part, R25, R22, scroll bar parts |
| `window.byn` `moveVertical`, wrapped Home/End/arrows | Pixel goal x for up/down; row edges on wrapped rows | `textview-caret.byn` (R10) |
| `window.byn` `copiesOnly` | A copy chord does not scroll | R29 |
| `editor/session.byn` affinity per undo group (`GroupAffinity`) | Restores affinity on undo | `Selection.affinity` in `before`/`after` (R9) |
| `buffer/buffer.byn` `normalized` | Sorted, merged selections | `textview-select.byn` (R8, L045) |

Midad keeps: the rope (`buffer/rope.byn`), `Buffer` (transactions, anchors, undo), `Session` commands (find,
regex, case folding, word count, comment, lines, multi-cursor commands), its keymap overrides
(`window.byn` chords for Home/End and page keys become `command` handling), documents, hot exit, status bar text,
find prompt.

## Shape
A control like `grid` (spec 017): a node with behavior kind `textView`, a state struct `UiTextView` kept by the
kit, and a fixed set of parts. Lines are not nodes.

```
textview (role .textArea | .textField)
├─ gutter band   clips; numbers, marks and fold chevrons as rects and batched runs
│  └─ text
├─ text band     clips; selection, highlights, current line, squiggles (rects and paths)
│  └─ text       batched glyph runs per (font, look); ghost and inlay runs in their looks; caret rects last
├─ scrollBar (block), scrollBar (inline)
└─ style probes (token looks, mark looks; never laid out, recorded or published)
```
The IME and AX proxy is not a node: the host's input view and the AX element of the view node take the text
protocol calls and route them to the focused view (P8 steps 5–7).

Band and text-child split, damage rects and the contained fast path are 017's (plan "Damage", "Record, contained
fast path"): this spec depends on 017 T10a and T10b and does not re-build them. Caret blink and selection changes
damage only their rects; typing damages the edited rows; scroll damages the bands.

## Where the code goes
`src/kit/ui/control/` (new files; `ui.byn` gets only the hooks every control has):

| File | Holds | Pure? |
|---|---|---|
| `textview.byn` | `ITextViewSource`, `ITextDecorations`, the structs, `UiTextView`, `uiFrame` overload, `Ui` calls | no |
| `textview-layout.byn` | A line → chunks → runs → rows: bidi, shaping through `kit.ui.shape`, clusters, caret stops, hit test, tabs, stand-ins, inline boxes (ghost, inlay, placeholder, marked text) | yes, over a fake shaper |
| `textview-wrap.byn` | UAX #14 wrap of a laid line at a width; display rows; the (line, row, px) anchor; folds → rows | yes |
| `textview-cache.byn` | Line cache: two tiers (shaped, wrapped), keyed by bytes, level, width, font; relocation; LRU | yes |
| `textview-select.byn` | Selection set: normalize, map through changes, the 006 moves per caret, mouse, column selection | yes |
| `textview-edit.byn` | Key and text → `TextEditRequest` (typing, delete by grapheme/word/line, kill, yank, transpose, paste, drop); marked text state | yes |
| `textview-paint.byn` | Visible rows → rects, paths (squiggles) and batched runs per band; damage rects | yes |
| `textview-deco.byn` | Decoration cache per line and revision; shifting spans and marks through changes (R21) | yes |
| `textview-access.byn` | AX attribute answers from the layout and the source (R18–R19a), UTF-16 through the source | yes |
| `textview-scroll.byn` | Momentum, rubber band, scroll bars, autoscroll, reveal | yes |
| `string-source.byn` | `StringTextSource`: `string` text, 006 undo, for fields and areas (R31) | yes |
| `popover.byn` | Text-range anchors on the overlay facility; `completion`, `hover`, `signature` kinds; key routing (R33–R35) | no |
| `look/controls.css` | `textview` parts, `token-*` and mark looks | — |

Outside: `kit.platform` scroll phases (`PlatformEvent.phase`, `momentum`), the P8 input view and AX element
(`platform/macos/appkit.byn`, `platform/macos/ax.byn`, `platform/ax.byn` new pulled attributes), `overlay.byn`
(anchor kind).

## Frame
1. **Entry.** `uiFrame(ref ui, to:, through: ref source)` reads each view's `revision` and `decorationRevision`.
   Unchanged and no input: nothing else (L050).
2. **Window.** From the anchor and the band height: the display rows to show plus 8 overscan, walking lines from
   the anchor line with `lineStart` and folds (sorted list; binary search). With wrap off, rows = lines.
3. **Lines.** For each line in the window: cache hit by (line start, bytes hash, level, width) → reuse; else `read`
   the bytes into the view's reused buffer, lay out (chunks for long lines, only those overlapping the horizontal
   window ± 1 chunk), wrap. Decorations: `styles` and `marks` for the window's byte range once, split per line.
4. **Paint.** Rects, squiggle paths and runs per band; batched runs per (font, look) as 017's grid paint; carets
   last (their own small chunk so a blink damages only them).
5. **AX.** Publish role, value revision, selection and frame; parameterized attributes are pulled on request
   (step 7 of P8) and answered from the cache, laying out off-window lines on demand into a side cache that does
   not evict the window's lines.

## Edits
```
key / text / IME commit / paste
  → textview-edit: TextEditRequest { edits per caret, cause, before, after }
  → source.edit(view, ref request)          app applies (or changes, or refuses)
  → ui.textChanged(view, changes, after?)    app reports what changed
  → select: map selections (or take `after`); cache: relocate lines below, drop touched lines;
    deco: shift cached spans and marks; damage edited rows; reveal primary caret
```
Typing coalescing for undo is the source's business; `cause` and the selections are what it needs. The view keeps
no copy of the text: after a change it re-reads only touched lines.

## IME
State in the view: `marked: string`, `markedSel: (start, length)` in the marked string, the carets it sits at.
Layout inserts the marked string as an inline run at each caret (underlined, R15) without touching the source.
`insertText` with marked text active → commit request `.imeCommit`; `unmarkText` → commit of the current marked
string; Esc, focus loss, click elsewhere → drop. `firstRectForCharacterRange` → primary caret's marked range rect
→ screen. Headless: P8 step 1's `marked <hex> sel <s> <n>` and `unmark` events already exist; add `commit <hex>`
and `cancel` script words so L047's generated scripts run without a screen.

## Accessibility
Publisher additions (`PlatformAxNode` text capability): AXNumberOfCharacters, AXSelectedTextRanges,
AXInsertionPointLineNumber, AXVisibleCharacterRange, AXPlaceholderValue; and the pull path: the element subclass
(as 017 T23a, `objc_allocateClassPair` + `@exportC` IMPs, `close.byn`'s pattern) answers
`accessibilityAttributeValue:forParameter:` for AXLineForIndex, AXRangeForLine, AXStringForRange,
AXAttributedStringForRange, AXBoundsForRange, AXRangeForPosition, AXRangeForIndex, AXStyleRangeForIndex, and
AXValue itself, by calling into the kit synchronously on the UI thread (the call already comes on the main
thread). Shared with 017 T23a: one subclass, two capabilities; whichever task comes first builds it.

## Decorations
Cache per laid line: spans and marks clipped to the line, tagged with `decorationRevision` and the source
revision they were computed at. On `textChanged`, spans after a change shift; a span containing an insertion grows
(R21); spans inside a deletion drop. `decorationsChanged(from:, until:)` drops the cache for the visible lines in
that range; the next frame asks again. Looks: `ui.textLook(view, "function.method")` registers a part name
`token-function-method` with prefix fallback; resolved by style probes as 017 R24.

## Long lines (R13)
A line over `chunkBytes` (16 KB) is cut into chunks at grapheme boundaries, preferring a space or a UAX #14
opportunity within the last 1 KB. Each chunk's width is measured once (shaped) and kept as a prefix sum, so the
horizontal window finds its chunks by binary search; only those are kept shaped. Over 64 KB bidi runs per chunk
with the line's level (R13a, the documented deviation). The caret, word moves and hit test cross chunk edges
through the prefix sums. Memory per line: the prefix sums (8 bytes per chunk) plus the shaped window.

## Scrolling (R28)
`kit.platform` gains the scroll and momentum phases (`NSEvent.phase`, `momentumPhase`): `began`, `changed`,
`ended`, `momentumBegan`, … in `PlatformEvent` and the script line (`scroll 0 -40 at 10 10 precise phase changed`).
The view follows the OS's momentum (no own inertia on macOS), rubber-bands past the ends with AppKit's constants,
and keeps the frame budget by reusing laid lines (only entering rows are laid out). The fling script of r2 runs
headless through these lines (L044 counts).

## Single line and `UiField` (R30–R32)
Steps, each keeping every existing test green:
1. `StringTextSource` wraps `TextField`'s content and undo as they are (`edit/field.byn`), so the view can run
   over the same text.
2. `UiField` builds a view in `.singleLine` / `.area` mode over that source instead of its row pool and
   `FieldLayout`; `TextField`'s public API stays as a facade (tests call it), delegating moves to
   `textview-select` and edits to the source.
3. `FieldLayout`, `FieldView` and the pool in `UiField` retire once nothing calls them (cleanup script, not
   deletion, per conventions).
The grid editor (017 R21) changes nothing in 017's code: it uses `UiField`, which is now the view.

## Popovers (R33–R35)
`OverlayKind` gains `popover` with an anchor that is either a node (today) or a (view, offset, until) text range.
Placement each frame after layout: the anchor rect from `rangeRects`; below the line, else above; shifted inside
the window; hidden when the anchor is out of the text band. Key routing: the view's key handler asks its open
completion popover first, for the listed keys only. The popover never becomes the focus; AX links it with
AXLinkedUIElements on the text element.

## Testing
- Headless first: a fake `ITextViewSource` over a `string` and over a counting, chunked "200 MB" generator (lines
  made on demand, no 200 MB in memory) for L044 and R37–R42 headless numbers.
- Torture: spec 008's corpus through the view (bidi, ZWJ, CRLF, controls, long lines) for L049 and goldens.
- `UiTest` scripts for moves, mouse, IME, popovers; `UiFuzz` for L045–L047.
- Native: `ui-check-macos` cases, axprobe dumps (L052), the r2 probes (`r2-act.sh`) against a Midad-shaped demo
  (`src/demos/textview`, Midad's `Look.editor`) for R36–R43 screen numbers.

## Risks
- **P8 is not done.** NSTextInputClient and AX pull (P8 steps 5–7) are prerequisites; P8's Bayān dependency 1
  (nullable callback pointers) is unverified on 0.5.6. T2 checks it first.
- **017 T10a/T10b** (damage rects, contained fast path) are shared; if 017 has not built them, T5 builds them as
  017 specifies.
- **Midad's move to `Ui`** is larger than the view (status bar, find prompt, tabs). Lawh's demo must prove the
  budgets before Midad pays for it (T26).
- **Bayān 0.5.6 leaks strings**: `TextEdit.text` and `StyleSpan` lists are reused buffers; the view makes no
  string per frame (only per edit), so R42 holds before 0.5.7 except the per-edit string.
