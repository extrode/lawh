# Plan 025 — Markdown in the text view (Midad): L2–L7, A6, A7

**Status: proposed.** A design, not a decision: nothing here is approved, and only A6 and A7 are built. Code locations
and line numbers are as found when it was written and were not all verified; check them before starting a slice. "L1"
is spec 019.

**What was built differs from the design below:** A6 composes the frame's changes into one list as they are reported
(`TextViewport.composed`), so `lineOf` is asked once, at the frame; the top line is still found through each report in
turn. A7 is `tests/control-textview-large-file.test.byn`, `@nightly` (`bayan test --nightly`); its source is fixed-width lines
read with `File.read`, not a testkit helper.

### 1. Feature Designs (L2–L7, A6, A7)

#### A6 — Several `textChanged` per Frame Keeping the Line Cache
- **Smallest additive public API:** None. Pure internal fix to `Ui.textChanged` / `UiTextView.takeChanges` (`src/kit/ui/control/ui.byn:4582`, `src/kit/ui/control/textview.byn:470-474,553-560`).
- **Where it lands:**
  - `src/kit/ui/control/textview.byn` (`UiTextView.pending` → `List<List<TextChange>>` or a composed `List<TextChange>` via `TextChange` composition; `takeChanges` replays each batch in order through `port.textChanged`, `scroll.ltr.follow`, `scroll.rtl.follow`).
  - `src/kit/ui/control/ui.byn:4582` (`textChanged` appends a batch instead of overwriting `pending` and setting `batches > 1` to drop the cache).
  - `src/kit/ui/control/textview-cache.byn` (ensure `TextViewport.textChanged` can be called repeatedly before `frame()` without requiring `source.lineOf` on intermediate revisions — i.e., defer `lineOf` resolution until `frame()`/`catchUp()` after all batches have shifted `start`/`next`).
- **Hard parts:**
  - **Coordinate spaces:** Batch $k+1$ is in the coordinates produced by batch $k$, while `source` is already at the final revision. `port.textChanged` currently calls `source.lineOf` immediately; if `batches > 1`, intermediate calls must only shift byte offsets (`start`, `next`, `anchorStart`) and drop touched entries, then resolve `line = source.lineOf(...)` once at the end.
  - **1 GB files:** Composing or replaying $N$ small batches must stay $O(\text{cached lines} \times \text{batches})$ (or $O(\text{cached lines} + \sum |\text{batch}|)$ if composed), never scanning the document.
  - **Folds & marks:** `deco.shift`, `port.gaps.shift`, `ed.selections.map` already run inside `ui.textChanged` per call, so they are already in sync; `foldChange` needs the same multi-batch composition or list replay.
- **Tests:** `tests/control-textview-cache.test.byn`: emit 2–5 `textChanged` calls before one `uiFrame` (inserts above/below/inside window, mixed with deletes); assert `port.relocated > 0`, `port.laid` equals only touched lines, and final layout equals fresh-frame layout (L044, L051).
- **Size:** **S** (~150–250 LOC, 1 day).
- **Dependencies:** None.
- **TextKit 2 / CodeMirror 6:** CM6 composes `ChangeSet`s algebraically (`ChangeSet.compose`) into a single map before updating view state; TextKit 2 batches edits inside `performEditingTransaction`. Replaying shifts on cached entries and resolving `lineOf` once is Lawh's thin equivalent.

---

#### A7 — 1 GB Real-File Source Test
- **Smallest additive public API:** None (test-only, unless a bug is uncovered in `i64` offset math).
- **Where it lands:**
  - `tests/control-textview-large-file.test.byn` (new) + a small disk-backed `ITextViewSource` helper in `src/kit/ui/testkit/text-sources.byn` (sparse file or generated 1 GB temp file using `fs` seek/read + chunked line-offset index).
- **Hard parts:**
  - **1 GB files / memory:** Must not allocate a 1 GB buffer in Bayān; use sparse/chunked file generation and a block-indexed line table (e.g. 64 KB blocks) or mmap/pread.
  - **CI time & disk:** Gate behind an env var (e.g. `LAWH_1GB_TEST=1`) or use a sparse file on APFS/ext4 so it runs fast without writing 1 GB of zeroes on every local test run.
  - **32-bit overflow checks:** Verify `TextViewport`, `TextAccess` (UTF-16 mirror), `TextScroll`, `TextMarks`, and `TextFolds` use `i64` everywhere (no `i32` truncation of byte/UTF-16 offsets).
- **Tests:** Open 1 GB file, jump to start/middle/end, scroll, edit 1 byte at offset ~900 MB, verify `reads`/`bytesRead` match 100 KB baseline (L044), `TextAccess` mirror stays $\le 1\text{ MB}$ (R19a).
- **Size:** **S** (~200 LOC, 1 day).
- **Dependencies:** None.

---

#### L2 — Bidi Isolates Over Byte Ranges (No Control Characters in Text)
- **As built (differs from the design below):** the isolates are not on `LineShape` but come from a method of their own with an empty default, `ITextViewSource.isolates(view, at: line, to: ref List<BidiIsolate> found)`, asked wherever `shape` is. A list on `LineShape` made it a type that is not copied implicitly, which broke apps that keep shapes; as a method, `LineShape` stays as it was and an app without isolates changes nothing. The range type is `BidiIsolate` in `kit.ui.text`, and the resolver's function is `Bidi.resolveIsolated`. Of two ranges that cross, the one starting later is ignored.
- **Smallest additive public API:**
  Extend `LineShape` (`src/kit/ui/control/textview.byn:87`) with an optional list of isolates for the line:

  public struct BidiIsolate {
      public i64 start    // byte offset in source, clamped to line
      public i64 until    // byte offset in source
      public BidiBase base = BidiBase.detect // .ltr (LRI), .rtl (RLI), .detect (FSI)
  }

  Add `public List<BidiIsolate> isolates = List<BidiIsolate>()` to `LineShape` (and compare it in `LineShape.matches`).
  *(Alternative: a `MarkKind.isolate` in `ITextDecorations.marks`, but `LineShape` is already the structural layout input queried before shaping and compared for cache invalidation.)*
- **Where it lands:**
  - `src/kit/ui/text/bidi.byn`: add an overload `Bidi.resolve(ReadOnlySpan<u8> text, as BidiBase base, with ReadOnlySpan<BidiRange> isolates)` that injects virtual LRI/RLI/FSI and PDI into the UAX #9 X5a–X5c / X6a stack at character boundaries without mutating `text` or shifting `starts[]` byte offsets.
  - `src/kit/ui/control/textview.byn` (`BidiIsolate`, `LineShape.isolates`, `LineShape.matches`).
  - `src/kit/ui/control/textview-layout.byn` (`TextLayout.plan` passes line-relative `isolates` to `Bidi.resolve`).
  - `src/kit/ui/control/textview-chunks.byn` (clip isolates to chunk boundaries for long lines > 64 KB).
- **Hard parts:**
  - **UAX #9 nesting & overlapping ranges:** Clamp/split or drop overlapping (non-nested) isolate ranges; enforce `maxDepth = 125` (`bidi.byn:35`).
  - **Caret, selection, hit test:** Because no bytes are inserted, `TextCluster.start`/`until` remain exact source byte offsets; caret visual/logical walk and `LaidLine.hit` work automatically over the resulting `levels`.
  - **Wrap:** UAX #14 wrap (`textview-wrap.byn`) already reorders each wrapped row using the whole line's resolved levels; virtual isolates automatically carry across wrapped rows.
  - **IME:** `textview-preedit.byn` splices marked text into a line; isolate offsets past the caret must shift by `marked.bytes.length` during preedit layout.
  - **AX:** No control characters in text means `AXValue` / `AXStringForRange` stay 100% pure source text (L048, L052).
- **Tests:** `src/kit/ui/text/bidi.test.byn` (compare virtual isolates against real U+2066/2067/2068/2069 stripped of control chars — levels must be identical); `tests/control-textview-shape.test.byn` (Arabic line with English URL/code and Markdown table cells `| a | عربي | b |`, caret walk, hit test, wrap, copy/AX unchanged).
- **Size:** **M** (~400–600 LOC, 2–3 days).
- **Dependencies:** None.
- **TextKit 2 / CodeMirror 6:** CM6 uses `Decoration.mark({ attributes: { dir: "ltr" } })` (CSS `unicode-bidi: isolate` in the DOM). TextKit 2 relies on `NSWritingDirectionAttributeName` (`NSTextWritingDirectionEmbedding`/`Override`, or explicit isolate characters). Virtual UAX #9 isolates in `bidi.byn` are cleaner than both: zero DOM overhead and zero invisible characters polluting offsets.
- **Owner decisions:**
  1. *(Decided: neither; `ITextViewSource.isolates`, see "As built".)* Put `isolates` on `LineShape` (fetched via `ITextViewSource.shape`) or on `ITextDecorations`? (`LineShape` is recommended because it already triggers re-layout on change, whereas `ITextDecorations` is paint-only today.)
  2. Policy for overlapping (improperly nested) isolate ranges: ignore the later overlapping one, or split? (Recommend: ignore/drop non-nested overlaps, documented in contract.)

---

#### L3 — Real Bold, Italic, Line-Through; Font-Family / Font-Size Inside a Line
- **Smallest additive public API:**
  No new `Ui` methods needed — `ui.textLook(view, name)` and `StyleSpan` already exist. Extend CSS properties + `TextTokenLook`:
  - CSS (`src/kit/css/properties.byn`, `src/kit/ui/style/groups.byn`, `resolver.byn`): add `font-style` (`normal | italic`), `text-decoration-line` (`none | underline | line-through`). `font-family`, `font-size`, `font-weight` already exist in `TextStyle`.
  - `TextTokenLook` (`src/kit/ui/control/textview-look.byn:13`): add `italic: bool`, `strike: bool`, `underline: bool`, `family: string`, `size: f64` (0 = inherit view font), `weight: f64` (real weight, replacing fake double-strike bold).
  - `ITextShaper.shape` (`src/kit/ui/control/textview-layout.byn:30`) & `Platform.shapeRun` (`src/kit/platform/platform.byn:1105`): add `weight: f64 = 400.0, italic: bool = false` (or a `FontSpec` struct) so CoreText resolves real bold/italic faces via `CTFontDescriptorCreateCopyWithSymbolicTraits` / weight traits.
- **Where it lands:**
  - `src/kit/css/properties.byn`, `src/kit/ui/style/groups.byn`, `src/kit/ui/style/resolver.byn` (`font-style`, `text-decoration-line`).
  - `src/kit/platform/platform.byn`, `src/kit/platform/macos/native.byn` (pass weight + italic to CoreText font lookup; cache `CTFontRef` by `(family, size, weight, italic)`).
  - `src/kit/ui/control/textview-look.byn` (read `fontFamily`, `fontSize`, `fontWeight`, `fontStyle`, `textDecoration` from each probe; track `bool shapes` = true if any look overrides family/size/weight/italic).
  - `src/kit/ui/control/textview-layout.byn` (`TextLayout.plan` splits `.text` pieces at style boundaries *only* when a span changes shaping attributes `(family, size, weight, italic)`; color/background/strike-only spans stay in one shaped run for speed and Arabic ligature preservation).
  - `src/kit/ui/control/textview-cache.byn` (when a line has shaping-changing styles, `TextMarks.refresh` must run *before* or trigger re-layout of that line).
  - `src/kit/ui/control/textview-paint.byn` (draw real bold/italic glyphs — remove double-strike hack; draw `line-through` rect at `baseline - 0.3 * fontSize` or font x-height).
- **Hard parts:**
  - **Arabic shaping across style boundaries:** Splitting a `shapeRun` call inside an Arabic word breaks contextual joining (initial/medial/final forms). Color-only spans must NOT split runs; only font/size/weight/italic changes split runs (or shape with ZWJ context — flag for owner).
  - **Cache invalidation:** Currently `styles` are paint-only (changing a `StyleSpan` never re-shapes). With L3, changing a shaping-affecting `StyleSpan` must re-layout and re-wrap the affected line. Keep a fast path: if `!looks.shapes`, skip style-splitting completely (zero overhead for plain code editors).
  - **Baseline alignment:** Mixed font sizes on one line (e.g. inline code or headings) must align on a shared baseline (`maxAscent` of the row) rather than top-aligning.
  - **Line height:** Larger `font-size` on a heading line will clip unless L7 (per-row height) is in place; until L7 lands, document that `font-size` > `rowHeight` clips or clamp/defer tall headings to L7.
- **Tests:** `tests/control-textview-styles.test.byn`: real bold/italic/strike, inline monospace code in prose, mixed sizes on one line, hit-test/caret accuracy across font-size changes (L049), Arabic color-only span keeps joining, recolor-only still $\le 1\text{ ms}$ (T15 budget).
- **Size:** **L** (~700–1,000 LOC across CSS, platform/CoreText, layout, paint; 4–5 days).
- **Dependencies:** Independent of L7 for same-height inline styles (bold, italic, strike, inline code); **L7** is needed for tall headings (`# H1` at 28pt).
- **TextKit 2 / CodeMirror 6:** TextKit 2 stores `NSAttributedString` runs and splits CoreText `CTLine` runs at font/trait changes; CM6 uses DOM `<span>`s with CSS classes. Lawh's probe-based `TextTokenLook` + conditional run-splitting matches TextKit 2's performance while keeping CSS theming.
- **Owner decisions:**
  1. Should `font-style` / `text-decoration-line` be added to Lawh's general CSS engine (benefiting all controls) or only textview probes? (Recommend: general CSS engine — spec 018 T15 already notes CSS doesn't compute them yet.)
  2. Arabic ligature/joining across bold/italic boundary: accept run-split break (standard in CoreText/browsers when font changes) or add ZWJ context padding? (Recommend: standard run-split on font change; never split on color/strike/underline.)

---

#### L4 — Hidden Byte Ranges in a Line + Spec 018 T16 (`.ghost` / `.inlay`, Wrapped Rows, `inlayClick`)
- **Smallest additive public API:**
  - Extend `MarkKind` (`src/kit/ui/control/textview.byn:176`):

    public enum MarkKind {
        ...
        ghost
        inlay
        /// Bytes `[start, until)` are not drawn and take 0 width; caret/hit-test skip or collapse across them.
        hidden
    }

    *(Alternatively, `MarkKind.replace` where `text != ""` replaces `[start, until)` with an inline box and `text == ""` hides it — unifies hidden ranges and inline replacements cleanly.)*
  - Event for T16: `EventKind.control` with `key: "inlayClick"` (matching existing `foldToggle` / `gutterClick` convention), carrying the clicked mark's `start` offset (and optional `id` or index). Add `public i64 id = 0` to `TextMark` if apps need to distinguish multiple inlays at the same offset.
- **Where it lands:**
  - `src/kit/ui/control/textview.byn` (`MarkKind.hidden` or `.replace`, optional `TextMark.id`).
  - `src/kit/ui/control/textview-marks.byn` (collect `.ghost`, `.inlay`, `.hidden` per line into `TextMarkLine`; shift them through `textChanged`).
  - `src/kit/ui/control/textview-layout.byn` (`TextLayout.plan` skips/collapses `.hidden` byte ranges before shaping so they produce 0 clusters/glyphs, and inserts `TextInlineBox`es for `.ghost` and `.inlay` — `TextInlineBox` already exists at `textview-layout.byn:68`!).
  - `src/kit/ui/control/textview-wrap.byn` (wrap `.box` pieces across rows; handle multi-line `.ghost` text if needed by T16).
  - `src/kit/ui/control/textview-paint.byn` (shape and draw `.ghost` and `.inlay` box glyphs/backgrounds; add `TextPaint.inlayAt` mirroring `TextPaint.foldAt`).
  - `src/kit/ui/control/textview-select.byn` & `textview-input.byn` (caret movement skips over `.hidden` ranges in one step; `mouseDown` hit-tests `inlayAt` and posts `inlayClick`).
- **Hard parts:**
  - **Caret & selection across hidden ranges:** Moving Right from `start` of a hidden `**` must land at `until` (or past the first visible char, depending on whether the caret's line unhides it). When Midad unhides Markdown marks on the caret's line, moving onto a line changes its layout *during* selection update — `goalX` must be computed after the line re-layouts, or `decorationsChanged` must trigger a re-snap.
  - **Hit test & L049:** Hidden bytes have no visual width; clicking at the boundary maps to `start` (upstream) or `until` (downstream). Inlays have width but are not text: clicking an inlay emits `inlayClick` and does not place a caret inside it.
  - **RTL & Bidi:** Hidden bytes must be excluded *before* `Bidi.resolve` so hidden Markdown punctuation (`**`, `` ` ``, `[`) does not distort Arabic bidi levels!
  - **IME & AX (L048, L052):** `AXValue`, `AXStringForRange`, and Copy/Cut MUST still see the full underlying source text (including hidden bytes, excluding ghost/inlay text).
  - **1 GB files / long lines:** Marks are already queried per visible line only (`TextMarks.refresh`).
- **Tests:** `tests/control-textview-marks.test.byn`: T16 `.ghost` and `.inlay` on single & wrapped lines, `inlayClick` hit test, L048 (AXValue, copy, caret moves unchanged with ghost/inlay); hidden ranges in LTR/RTL/wrapped lines, caret skipping, toggling hidden on/off when caret enters/leaves a line.
- **Size:** **L** (~600–900 LOC, 3–4 days).
- **Dependencies:** None (builds directly on existing `TextInlineBox` in `textview-layout.byn` and `TextMarks` in `textview-marks.byn`).
- **TextKit 2 / CodeMirror 6:** CM6 uses `Decoration.replace({ widget })` (empty widget = hidden) and `Decoration.widget({ side })` (inlay/ghost), plus `atomicRanges` so the cursor jumps over hidden spans. TextKit 2 uses `NSTextAttachment` for inlays and custom `NSTextLayoutFragment` / invisible attributes for hiding. CM6's `replace` + `widget` model maps 1:1 to `MarkKind.hidden`/`.inlay`/`.ghost`.
- **Owner decisions:**
  1. Separate `MarkKind.hidden` vs unified `MarkKind.replace` (empty `text` = hidden, non-empty = inline replacement)? (Recommend: `MarkKind.hidden` for clarity, or `replace` if Midad also wants `[link](url)` → `link` with an icon.)
  2. When a selection spans across a hidden range, should Backspace delete the hidden bytes too (standard source-offset behavior) or skip them? (Standard: `TextView` never edits; it sends the selection's byte range to `ITextViewSource.edit`, and Midad decides.)

---

#### L5 — App Node (`ui.image`) in a Block Under a Line, Moving With It
- **Smallest additive public API:**
  Generalize `TextGap` (`src/kit/ui/control/textview-gaps.byn:10`) or add a parallel block-widget API on `Ui`:

  public struct TextBlock {
      public i64 after       // 0-based line (-1 = above first line), same as TextGap
      public NodeId node     // app-owned node (e.g. ui.image(...)), child of textBand or mounted by textView
      public f64 height      // height in points (or 0 to use node's measured height)
  }
  // On Ui:
  public void setTextBlocks(ref this, NodeId view, to ReadOnlySpan<TextBlock> blocks) uses alloc

- **Where it lands:**
  - `src/kit/ui/control/textview-gaps.byn` (or new `textview-blocks.byn`): track `TextBlock`s by line/byte offset, shift through `textChanged`, hide inside folds (exact same lifecycle as `TextGaps`).
  - `src/kit/ui/control/textview-cache.byn`: reserve vertical space under `after` line (with L7: exact `height` in points; before L7: `ceil(height / rowHeight)` gap rows).
  - `src/kit/ui/control/ui.byn` (`uiFrame` / layout pass): position visible `block.node`s at `(band.x + inset, lineBottomY)` clipped to `textBand`, and set off-screen `block.node`s hidden (`display: none` or clipped out) so layout/paint cost stays bounded (L044).
  - `src/kit/ui/control/textview-input.byn`: hit-test `block.node`s before `textBand` so clicks/drags on an embedded widget reach the node (or let clicks pass through if non-interactive).
- **Hard parts:**
  - **Node ownership & clipping:** `block.node` must be a child of `textBand` (which has `clips = true`) so it clips cleanly at the top/bottom of the viewport during smooth scrolling without overlapping the gutter or toolbar.
  - **Layout & damage:** Moving a node on scroll must update its layout box without triggering a full-tree style recalc (L011, L022).
  - **Accessibility:** Embedded `ui.image` nodes should appear as children of the text view (or siblings in the AX tree) with their own alt text, without corrupting `AXValue` of the text view.
  - **1 GB files:** Block list is sparse (tens/hundreds of images, not millions of lines); binary search by line/offset is $O(\log B)$, matching `TextGaps`.
- **Tests:** `tests/control-textview-blocks.test.byn`: attach `ui.image` under line 5, scroll past it and back, insert/delete lines above it (verify it moves with line 5), fold over line 5 (verify it hides), verify hit-test and clipping at viewport edges.
- **Size:** **M** (~400–600 LOC, 2–3 days; smaller if built on `TextGaps` + L7).
- **Dependencies:** Can be prototyped on `TextGaps` (quantized to `rowHeight`), but **L7** is needed for exact arbitrary pixel heights without awkward padding.
- **TextKit 2 / CodeMirror 6:** CM6 uses `Decoration.widget({ block: true, side: 1 })` which inserts a DOM block element between lines and tracks its height in the `HeightMap`. TextKit 2 uses `NSTextAttachmentViewProvider` on a dedicated attachment paragraph. Lawh's `TextBlock` over `TextGaps` + `textBand` child positioning is the direct native equivalent.
- **Owner decisions:**
  1. Should `setTextBlocks` take arbitrary `NodeId`s (any Lawh control/container) or only `ui.image`? (Recommend: `NodeId` — same cost, works for images, horizontal rules, and future interactive blocks.)
  2. Does `TextBlock.height` come from the app (explicit `f64`) or from Lawh's layout measurer? (Recommend: explicit `f64` first, with `0` meaning "measure node" as an optional follow-up.)

---

#### L6 — Platform: Image Data (PNG) from Clipboard and Drop (+ Fake Platform)
- **Smallest additive public API:**
  Mirror the existing streaming clipboard text API (`Platform.openClipboardText`, `src/kit/platform/macos/clipboard.byn`) and `PlatformEvent`:
  - **Clipboard (on `Platform`):**

    public bool clipboardHasImage(ref this)
    public List<u8> clipboardImagePng(ref this) uses alloc   // returns PNG bytes, empty if none
    public void setClipboardImagePng(ref this, ReadOnlySpan<u8> png) uses alloc // for fake host & tests

  - **Drop (on `Platform` / `PlatformEvent`):**
    - Add `public bool hasImage = false` (or `List<u8>` / handle) to `PlatformEvent` for `dragEnter`/`dragOver`/`drop`, OR keep `PlatformEvent` small and add `Platform.takeDropImagePng(ref this) -> List<u8>` (populated on `drop` when the pasteboard contains image data, cleared after read).
    - Fake platform / headless script: `paste-image:<hex>` or `setClipboardImagePng`, and `drop-image:<hex>@XxY`.
- **Where it lands:**
  - `src/kit/platform/platform.byn` (`IPlatformHost`, `Platform` methods, fake host storage `List<u8> fakeClipboardPng`, `List<u8> fakeDropPng`).
  - `src/kit/platform/macos/clipboard.byn` (`NSPasteboard`: read `"public.png"` directly; if absent, read `"public.tiff"` and convert to PNG via `NSBitmapImageRep` `representationUsingType:properties:` `NSBitmapImageFileTypePNG` — macOS screenshots and Safari copies are often TIFF!).
  - `src/kit/platform/macos/drop.byn` (register `"public.png"` and `"public.tiff"` in `registerForDraggedTypes:` at `drop.byn:97`; in `performDragOperation:`, extract PNG bytes from `draggingPasteboard` and store for `takeDropImagePng`).
  - `src/kit/ui/control/textview-transfer.byn` (when ⌘V finds no text or app wants image paste, emit a `command` or `pasteImage` event so Midad can save the PNG and insert `![](...)`).
- **Hard parts:**
  - **macOS TIFF vs PNG:** Many macOS apps put TIFF on `NSPasteboard` without PNG. Converting TIFF → PNG in `macos/clipboard.byn` ensures Midad always gets PNG bytes.
  - **Large images:** A 4K Retina screenshot PNG can be 5–15 MB; `List<u8>` handles this cleanly without creating a Bayān `string` (which isn't freed in 0.5.6).
  - **Drop with file URLs vs raw image data:** Dragging a `.png` file from Finder gives `public.file-url` (already supported); dragging an image from a browser gives `public.png`/`public.tiff` (and sometimes also a URL). Keep both accessible.
- **Tests:** `tests/platform-clipboard-image.test.byn` (fake host round-trip for clipboard PNG + drop PNG); `src/kit/platform/macos/drop.test.byn` & `native-string.test.byn` (private `NSPasteboard` PNG + TIFF-to-PNG conversion on macOS).
- **Size:** **M** (~300–450 LOC, 2 days).
- **Dependencies:** None (completely independent of L2–L5, L7).
- **TextKit 2 / CodeMirror 6:** Both delegate image paste/drop to the host platform (`NSPasteboard` / `DataTransfer.files` & `items`) and let the app decide how to store the asset and insert Markdown.
- **Owner decisions:**
  1. Should `clipboardImagePng` return `List<u8>` directly (simpler, fine for 1–20 MB PNGs) or use the 256 KB streaming handle pattern (`openClipboardImage`/`readClipboardImage`)? (Recommend: `List<u8>` — PNGs are bounded and `List<u8>` is freed normally, unlike `string`.)
  2. When a pasteboard has *both* text and an image (e.g. copied from a browser or Keynote), does `ui.textView` ⌘V prefer text (default) or let the app intercept via `command`? (Recommend: `command` fires first anyway — T12b — so Midad can check `clipboardHasImage()` on `cmd-v` when it wants.)

---

#### L7 — Own Height Per Row Instead of Uniform `TextViewport.rowHeight`
- **Smallest additive public API:**
  - Extend `LineShape` (`src/kit/ui/control/textview.byn:87`):

    public f64 rowHeight = 0.0   // 0 = use view's default TextViewport.rowHeight; > 0 = this line's row height

    (And/or derive row height automatically from the max `fontSize` / line-height of L3 spans on that row, with `LineShape.rowHeight` as an explicit floor/override.)
  - Extend `TextBlock` (L5) to carry exact `f64 height` in points instead of integer gap rows.
- **Where it lands (touching every vertical coordinate calculation):**
  - `src/kit/ui/control/textview-cache.byn`:
    - `TextCachedLine` stores `f64 rowHeight` (or per-wrapped-row `List<f64> rowHeights` if a line has mixed sizes across wrapped rows).
    - `TextViewport.lineTops` (`textview-cache.byn:201`): replace `f64(n) * rh` with summing each line's `rowHeight * rows + blockHeight` upward and downward from `anchor`.
    - `TextViewport.visibleLines`, `contentHeight`, `scrollTop`: replace `averageRows() * rowHeight` with `averageLineHeight()` (mean height of cached lines, in points) so scrollbar thumb/position stays $O(1)$ on 1 GB files without indexing every line.
    - `anchor.offset`: clamp to `[0, anchorRowHeight)` instead of `[0, rowHeight)`.
  - `src/kit/ui/control/textview-scroll.byn`:
    - Pixel scroll delta walks lines/rows subtracting each row's own height instead of dividing by `rowHeight`.
    - Scrollbar drag maps `y / contentHeight` to `line` using `averageLineHeight()`, then snaps to exact heights in the window.
  - `src/kit/ui/control/textview-paint.byn`:
    - `TvPainter` advances `y` by each row's own height; current-line tint, selection rects, caret rect height, and gutter line numbers (`lineTops`) all use that row's height and baseline.
  - `src/kit/ui/control/textview-input.byn` & `textview-select.byn`:
    - `rowAt(y)` / `hitRow(y)` walks `lineTops` / row heights instead of `floor(y / rowHeight)`.
    - PageUp/PageDown accumulates row heights until `>= viewport.height` instead of `floor(height / rowHeight)` rows.
  - `src/kit/ui/control/textview-access.byn`:
    - `AXBoundsForRange` uses each row's actual `(y, height)`.
- **Hard parts:**
  - **1 GB files & Scrollbar stability (R4, L044):** You cannot store a Fenwick tree of 20 million lines. Keep Lawh's existing anchor-based model `(anchor.line, anchor.row, anchor.offset)` + `averageLineHeight()` for the scrollbar estimate, and exact per-row heights only inside the cached window (plus exact heights for sparse `TextBlock`s).
  - **Scroll-up stability:** When scrolling up into uncached tall headings, the anchor stays pinned to the top visible line/row, so nothing jumps downward; only the scrollbar thumb smoothly adjusts as `averageLineHeight()` refines.
  - **Hit test & L049:** Every place that did `y / rowHeight` must be audited and replaced with a single helper on `TextViewport` (`rowAtY(f64 y)` and `rowRect(i64 line, i64 row)`).
  - **Wrap + mixed sizes:** If a single wrapped paragraph has a tall inline span on row 2 only, either every row of the line takes the line's max height (simpler) or `TextWrappedLine` stores `f64 height` per `TextWrapRow` (accurate).
- **Tests:** `tests/control-textview-heights.test.byn`: mix of 40pt H1, 22pt body, 16pt code, and 200pt `TextBlock`s; verify `lineTops`, hit-test inversion (L049), caret/selection paint, PageUp/PageDown, scrollbar drag, smooth wheel scroll across height transitions, and L044 on 200 MB/1 GB source.
- **Size:** **XL** (~900–1,400 LOC across 6+ files; 5–7 days).
- **Dependencies:** Should land **last**, after L3 and L5, so it can directly consume L3's font-size metrics and L5's block heights.
- **TextKit 2 / CodeMirror 6:** CM6 maintains a B-tree `HeightMap` of measured line/block heights (exact for visited lines, estimated for unvisited). TextKit 2 uses `NSTextViewportLayoutController` with an anchor fragment and estimated content size for unlaid fragments. Lawh's `(line, row, offset)` anchor + `averageLineHeight()` is essentially TextKit 2's exact strategy — and scales to 1 GB files where CM6's DOM/HeightMap would struggle.
- **Owner decisions:**
  1. Per-line uniform height (`LineShape.rowHeight` / max of line) vs per-wrapped-row height? (Recommend: per-wrapped-row `height` on `TextWrapRow` if L3 allows mixed sizes in one paragraph; otherwise per-line is simpler and sufficient if headings are whole lines.)
  2. Caret height on a mixed-size line: full row height (standard on macOS/TextKit 2) or local cluster's font height? (Recommend: full row height.)

---

### 2. Recommended Implementation Order (Mergeable Slices)

Each slice is independently testable, shippable, and keeps all existing laws (L044–L053) green:

1. **Slice 1 — A6 (Multi-`textChanged` cache preservation)** `[S]`
   *Why first:* Zero API surface, immediately eliminates cache thrashing during Midad's multi-edit/formatting frames.
2. **Slice 2 — A7 (1 GB real-file source test)** `[S]`
   *Why second:* Establishes the 1 GB regression gate before touching layout, marks, or vertical geometry.
3. **Slice 3 — L6 (Platform PNG clipboard & drop + fake host)** `[M]`
   *Why third:* Fully independent of `textview-layout` / `textview-cache`; unblocks Midad's image paste/drop workflow early.
4. **Slice 4 — L2 (Virtual bidi isolates in `bidi.byn` + `ITextViewSource.isolates`)** `[M]`
   *Why fourth:* Cleanly contained in `bidi.byn` and `textview-layout.byn`; unblocks Arabic + code/URL/table rendering before adding inline boxes and style runs.
5. **Slice 5 — L4 (Spec 018 T16 `.ghost`/`.inlay` + `inlayClick` + `MarkKind.hidden`)** `[L]`
   *Why fifth:* Completes T16 and adds hidden Markdown syntax marks; builds on `TextInlineBox` and must precede L7 so wrapped-row box layout is already solid.
6. **Slice 6 — L3 (Real bold, italic, line-through, inline `font-family`/`font-size`)** `[L]`
   *Why sixth:* Adds CSS properties, CoreText font traits, and conditional run-splitting; works immediately for bold/italic/strike/inline code at uniform `rowHeight`.
7. **Slice 7 — L5 (App `NodeId` / `ui.image` block under a line)** `[M]`
   *Why seventh:* Can land on `TextGaps` (quantized height) or directly alongside L7's exact height.
8. **Slice 8 — L7 (Variable per-row height across cache, scroll, hit test, paint, scrollbar)** `[XL]`
   *Why last:* Largest blast radius; consumes L3's heading sizes and L5's block heights in one clean pass over vertical geometry.
