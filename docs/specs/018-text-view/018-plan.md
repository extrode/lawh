# 018 plan — Text view
Spec `018-spec.md`, tasks `018-tasks.md`. Revised after Neon's review (2026-12-18; "Review" at the end). Inputs: Midad at `41eeb3c` (read only), Lawh `kit.ui.text`,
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
│  ├─ text       batched glyph runs per (font, look); ghost and inlay runs in their looks
│  └─ caret      the carets' rects (and the split caret's two halves); a blink edits only this node's paint
├─ scrollBar (block), scrollBar (inline)
└─ style probes (token looks, mark looks; never laid out, recorded or published)
```
The IME and AX proxy is not a node: the host's input view and the AX element of the view node take the text
protocol calls and answer from the window store the kit pushes ("AX and IME callbacks" below; P8 steps 5–7).

Band and text-child split, damage rects and the contained fast path are 017's (plan "Damage", "Record, contained
fast path"), built once in T2b for both specs. A blink damages only the caret node's rects; a selection change
only the changed rects (damage rects); typing the edited rows; scroll the bands.

### Renderer prerequisites (T2b, shared with 017)
- 017 T10a (`PaintInput.damage`) and T10b (`PaintInput.contained`, batched runs, `grid_record_us` and
  `grid_present_us` measured before and after), as 017's tasks write them.
- **Present without per-run lists.** `drawChunk` makes two fresh lists per glyph run (`present.byn:164-165`,
  `glyphs` and `points`) and fills them per glyph; keep both as presenter fields, cleared (not reallocated) per run,
  so a frame allocates nothing per run. On Bayān 0.5.6 a dropped list is not freed, so this is a leak per run per
  frame as well as a cost.
- **No copy of unchanged primitives.** `record` copies every run, rect, image and path of a node each time it
  re-records (`recorder.byn:320-325` calling `copiedRuns`, `copiedRects`, `copiedImages`, `copiedPaths`,
  `:381-413`), including the `glyphs.copy()` of each run, even when only the node's geometry or clip changed and
  its paint did not, and at opacity 1 where `faded` is the identity. Keep the chunk's lists when the paint input is
  unchanged (`samePaint`, `:444`) and the opacity is the same, and swap rather than copy when it changed at opacity
  1. Test: a scroll of the text band re-records with zero list copies (allocation count).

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
| `textview-access.byn` | The AX mirror (text, base, row starts and rects, line samples, IME fields), its updates per change and re-centering, and the answers to every attribute from it (R18–R19a) | yes |
| `textview-scroll.byn` | Momentum, rubber band, scroll bars, autoscroll, reveal | yes |
| `string-source.byn` | `StringTextSource`: `string` text, 006 undo, for fields and areas (R31) | yes |
| `popover.byn` | Text-range anchors on the overlay facility; `completion`, `hover`, `signature` kinds; key routing (R33–R35) | no |
| `look/controls.css` | `textview` parts, `token-*` and mark looks | — |

Outside: `kit.platform` scroll phases (`PlatformEvent.phase`, `momentum`), the P8 input view and AX element
(`platform/macos/appkit.byn`, `platform/macos/ax.byn`, `platform/ax.byn` the text capability; the window store's mirror fields), `overlay.byn`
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
   in the caret node, so a blink damages only them.
5. **AX.** Publish role, selection and frame through the publisher; update the AX mirror in the window store when
   the revision changed or the viewport left the mirror's middle half ("AX and IME callbacks").

## Edits
```
key / text / IME commit / paste
  → textview-edit: TextEditRequest { edits per caret, cause, before, after }
  → source.edit(view, ref request)          app applies (or changes, or refuses)
  → ui.textChanged(view, changes, after?)    app reports what changed
  → select: map selections (or take `after`); cache: relocate lines below, drop touched lines;
    deco: shift cached spans and marks; damage edited rows; reveal primary caret
```
Typing coalescing for undo is the source's business; `cause` and `before` are what it needs. The view keeps
no copy of the text: after a change it re-reads only touched lines.

The view keeps the pending request until the matching `textChanged` (or the next request), to know which caret
each change covers (spec R9's insertion bias). Mapping in one pass over the sorted changes and the sorted
selection ends: O(changes + selections). Then normalize; the primary is the merged selection containing the old
primary. Contract checks: changes unsorted or overlapping are a debug panic and a release diagnostic. Tests (T7):
the app applies edits unchanged and passes no `after` → the selections equal the request's proposal (property, all
causes, 1–10 000 carets); the app changes the edit (Return → Return + indent; `(` → `()` with `after`) → carets
after the indent and between the brackets at every caret; a change from no request (a reload inserting at a caret)
leaves that caret before the inserted text.

## IME
State in the view: `marked: string`, `markedSel: (start, length)` in the marked string, the carets it sits at.
Layout inserts the marked string as an inline run at each caret (underlined, R15) without touching the source.
Transitions (spec R16): `insertText` with marked text → commit request `.imeCommit` with the inserted text, and
`marked` cleared in the same step; `unmarkText` → commit of `marked` only if it is non-empty, then clear; cancel
(Esc, click, focus loss, another view) → clear `marked` first, then `discardMarkedText` on the input context, so
its possible `unmarkText` finds nothing. Lawh's `TextField` already drops marked text on a key or a press
(`edit/field.byn:232-238`); the view keeps that order. `firstRectForCharacterRange` → primary caret's marked range
rect → screen, answered from the window store like AX (below). Headless: P8 step 1's `marked <hex> sel <s> <n>`
and `unmark` events exist; add `commit <hex>` (an `insertText`) and `cancel` script words. L047's generated
scripts include, by name, `marked`, `commit`, `unmark` in a row (one commit), `commit` with different text than
marked, `cancel` then `unmark`, and `unmark` with empty marked text.

## AX and IME callbacks
**The constraint (checked).** AppKit asks AX and NSTextInputClient questions by calling Objective-C methods on the
main thread; Lawh answers through `@exportC` IMPs (`class_addMethod`). On the pinned Bayān 0.5.6 such an IMP gets
only `self` and `_cmd` and cannot reach the app's `Ui` or `ITextViewSource`:
- no module storage: Bayān §4.2 allows a module `var` only as `Atomic`, `Mutex` or `@threadLocal`, and module
  storage and `@threadLocal` are not built (Bayān `CHANGELOG.md`, 0.5.3: "module storage shared between workers,
  `@threadLocal` … are not built"); a `Mutex<T>` holds only sendable values, which a `Ui` is not;
- no stored callback state before 0.5.7 (`CHANGELOG.md` 0.5.6 and earlier: "stateless callbacks only");
- no address-of and no Bayān reference across C (§18: "no pointer arithmetic, indexing or address-of"; an
  `@exportC` signature takes only C types, and `out` is BYN2881), so no pointer to the app's state can be handed to
  AppKit as user data;
- so `close.byn:2-4` counts requests on an associated object and the host reads them on its next pass, and P8's
  plan (`2026-12-11-006-callback-backend.md:53-56`) answers questions "from values the program last pushed into
  the dictionary".
Bayān 0.5.7 (in Bayān's `CHANGELOG.md` dated 2026-12-18, not tagged yet, not Lawh's pin) adds stateful callbacks:
`Callbacks.reserve(move handler)` with `ScopedKey`, `UnregisterKey`, `PermanentKey`, and `p.value` through C
pointers. That gives the IMP a typed store instead of a dictionary, but the handler is an `Owned<dyn I>` moved into
the registry, so it still cannot borrow the app's `Ui` or source, which the app's loop owns.

**Decision: (c), both.** Now: (b) a pushed mirror. Later: (a) a Bayān way to lend the loop's state to a callback
("Midad fully ready" item 23), then T20c makes out-of-mirror answers exact. The mirror is not throwaway: it stays as
the answer path for everything inside the window, which is most of what VoiceOver asks.

**The mirror** (per window, for the focused text view; P8's dictionary on 0.5.6, a `PermanentKey` handler from
0.5.7), updated in step 5 of the frame:
- `length16` (AXNumberOfCharacters), the selections in UTF-16, the primary's line, AXVisibleCharacterRange;
- `text`: an `NSMutableString` holding the whole text when the source is ≤ `axWholeLimit` (1 MB), else the display
  rows of the viewport ± 2,000 rows, capped at 1 MB; `base16` its UTF-16 start. Updated by
  `replaceCharactersInRange:` per `TextChange` (not rebuilt), and re-centered (rebuilt) only when the viewport
  leaves its middle half or an `axMiss` asks;
- `rowStarts16` and `rowRects` for the mirrored rows (window points; the IMP converts to screen with the window's
  frame at answer time);
- `samples`: the UTF-16 start of every 1,024th source line, rebuilt per revision by shifting through changes
  (sources over 1 MB only);
- for IME: the marked range, the selected range, and the primary caret's rect.
The IMPs answer AX attributes, the parameterized ones (spec R19) and `firstRectForCharacterRange:`,
`characterIndexForPoint:`, `attributedSubstringForProposedRange:` from these; a request outside `text` answers the
estimate and appends `axMiss <start16> <length16>` to the event queue (P8 step 3's queue), which the next frame
handles by re-centering.

**What VoiceOver loses under (b)** (sources over 1 MB only; at or under 1 MB the mirror is the whole text and
nothing is lost):
- AXValue is the mirrored ~1 MB, not the whole document, so a client that reads AXValue whole (some scripting and
  braille tools) sees a part;
- the first ask outside the mirror is an estimate: AXLineForIndex / AXRangeForLine off by up to the sample interval
  (1,024 lines; with wrap on, also by the wrapped rows in between), AXStringForRange empty for the part outside;
  the ask after the next frame is exact. VO "read all" past the mirror's end may pause or skip a line at the edge;
- AXBoundsForRange off screen is estimated (it is off screen either way);
- VoiceOver's rotor and text search see only the mirrored text;
- the mirror is as fresh as the last frame: an ask between an edit and its frame sees the old text (≤ 1 frame;
  AXValueChanged is posted after the push, so VoiceOver's own reads follow it).

**Bayān ask (draft line for `~/Developer/ikhbat.org/handoff/` and the board):** "2026-12-18 lawh → bayan: a scoped
lend of a borrow to callbacks: while an `extern c` call runs (AppKit's `nextEventMatchingMask…` or `sendEvent:`),
let callbacks it triggers on the same thread reach a `ref` to a value of the caller's frame (e.g. `Callbacks.lend(ref
state) { … }` with a `ScopedKey<I>` whose handler is borrowed, not owned; re-entry rules as §18.1 rule 13). Why:
NSAccessibility and NSTextInputClient ask questions synchronously inside those calls, and the answers live in the
app's `Ui` and text source, which 0.5.7's owned handlers cannot borrow. Lawh works around it with a pushed mirror
(approximate outside a 1 MB window). Not blocking Lawh 018 except exact AX on large files (T20c)."

**Cost.** Mirror updates are per change (replace a range) and per re-center (≤ 1 MB build, at most once per
viewport move past the middle half). Budget: ≤ 0.3 ms per keystroke on a 1 MB source, ≤ 2 ms per re-center,
measured natively in T20b, inside R37's 3.5 ms.

Publisher additions (`PlatformAxNode` text capability): AXNumberOfCharacters, AXSelectedTextRanges,
AXInsertionPointLineNumber, AXVisibleCharacterRange, AXPlaceholderValue, search subrole; AXSelectedTextChanged and
AXValueChanged with VoiceOver's user-info keys. The element subclass for the parameterized attributes is shared with
017 T23a: one subclass, two capabilities; whichever task comes first builds it.

## Decorations
Cache per laid line: spans and marks clipped to the line, tagged with `decorationRevision` and the source
revision they were computed at. On `textChanged`, spans after a change shift; a span containing an insertion grows
(R21); spans inside a deletion drop. `decorationsChanged(from:, until:)` drops the cache for the visible lines in
that range; the next frame asks again. Looks: `ui.textLook(view, "function.method")` registers a part name
`token-function-method` with prefix fallback; resolved by style probes as 017 R24.

## Long lines (R13)
A line over `chunkBytes` (16 KB) is cut into chunks at grapheme boundaries, preferring a space or a UAX #14
opportunity within the last 1 KB. Cutting needs the bytes and grapheme breaks only, not shaping. Chunk x
positions are a **lazy** prefix sum (a Fenwick tree over chunk widths): each chunk starts with an estimate,
its character count × the average advance of the font at its size (measured once per font and size from a
sample string); when a chunk is shaped its exact width replaces the estimate (O(log chunks)), and the line's
total width and the horizontal scroll range follow. The horizontal anchor is (chunk, x in chunk), so a correction
to chunks to the left never moves what is on screen. The horizontal window finds its chunks by binary search on
the sums; only those ± 1 are shaped and kept. Opening a 1 MB line therefore shapes ~3 chunks, which is what makes
R41's open and key budgets reachable; an eager sum would shape all 64 chunks of a 1 MB line (and 640 of a 10 MB
one) first. Over 64 KB bidi runs per chunk
with the line's level (R13a, the documented deviation). The caret, word moves and hit test cross chunk edges
through the prefix sums. Memory per line: the tree (8 bytes per chunk), an `exact` bit per chunk, plus the shaped
window. Tests (T9): estimates replaced as a horizontal fling shapes chunks keep the visible glyphs still (no jump);
the total after shaping every chunk equals an eager sum.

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
- **P8 is not done.** Steps 4 (zero idle, tick timer) and 5–7 (input view, NSTextInputClient, answers from the
  store) are prerequisites (T2c, T19, T20b). P8's Bayān dependency 1 (nullable pointers in `@exportC`) shipped in
  Bayān 0.5.3 (Q1369); T2 confirms it compiles on 0.5.6.
- **The AX mirror** answers approximately outside a 1 MB window on large files until Bayān item 23; the owner
  judges it in hands-on.
- **017 T10a/T10b** are built once, in T2b, for both specs.
- **Midad's move to `Ui`** is larger than the view (status bar, find prompt, tabs). Lawh's demo must prove the
  budgets before Midad pays for it (T26).
- **Bayān 0.5.6 leaks strings**: `TextEdit.text` and `StyleSpan` lists are reused buffers; the view makes no
  string per frame (only per edit), so R42 holds before 0.5.7 except the per-edit string.

## Review (Neon, 2026-12-18) and what changed
Each point was checked against the cited code before changing anything.

| # | Point | Checked | Verdict and change |
|---|---|---|---|
| 1 | AX pull cannot call into the view from an `@exportC` IMP | `close.byn:2-4`; P8 plan `:53-56`, `:131-134`, `:244-245`; Bayān §4.2, §18, §18.1; Bayān `CHANGELOG.md` 0.5.3–0.5.7 | **Right** for the 0.5.6 pin. **Partly outdated** in its reasons: Bayān 0.5.7 (changelog dated today, untagged) adds stateful callbacks (`Callbacks.reserve`, key types) and `p.value` through C pointers, which answers P8's break (c) for `@cLayout` data; and §4.2 does allow module `var`s as `Atomic`/`Mutex`/`@threadLocal` (not built). The conclusion still holds on 0.5.7, because a registry handler is owned, not borrowed. Chose (c): the pushed mirror now, a Bayān lend later (item 23, T20c); losses listed above. |
| 2 | IME double commit | `edit/field.byn:232-238, 299-340` | Right. Rules written into R16, plan "IME", L047, T10's named cases. |
| 3 | Lazy chunk widths | spec R13, R41 | Right: an eager sum shapes the whole line. R13 and "Long lines" now lazy. |
| 4 | Edit contract | spec R9, R12 | Right on all five. `after` is a proposal; `TextChange` sorted and non-overlapping in old coordinates; insertion bias defined (own caret after, others stay, with the reason); primary follows the merged selection; changed-edit tests in T7. |
| 5 | Renderer prerequisites | `present.byn:160-181`, `recorder.byn:285-325, 381-413, 444` | Right. Caret node (R25, R1, Shape), T2b shared with 017, present buffers reused, unchanged primitives not copied. One precision: the copies happen on every re-record (`record` at `:320-325`), so the saving is on scroll and geometry changes; a paint change already returns early when runs are equal (`sameRuns`, `:136`). |
| 6 | Split T12, earlier demo harness | tasks | Done: T12a, T12b; T17b before phase 3. |
| 7 | Checklist additions | `rope.byn:1-27`; `platform.byn:275-277` | Done. Two corrections: Midad's rope **already** keeps UTF-16 sums per node (pieces counted lazily by `measureUtf16`), so the Midad item is "verify", and UTF-16 mapping is optional with `Utf16Scan` for small sources; the platform already has plain-text clipboard calls (`clipboard`, `setClipboard`), so the platform item is large copies and drag and drop between apps. |
| 8 | AX test over 16 MB | — | Added to R19 and T20a. |
