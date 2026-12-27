# 017 — Data grid
Status: draft (2026-12-18); nothing built. Revised 2026-12-18 for instant sort, streaming load and rename
(R44–R58; study `docs/architecture/020-flat-and-file-pilot.md`), and again after Neon's review of that
revision (NO-GO, seven points; response at the end of `017-plan.md`), and after a third review (NO-GO, four
points: R37, R45, R46, R58; response at the end of `017-plan.md`). Visible-first sort (decision 009, the owner's
direction; Neon's NO-GO answered in the decision, **pending re-review**) then changed R44, R46, R48 and R58.
Created: 2026-12-18

Research and verdict: `docs/architecture/015-data-grid-research.md` (build our own, canvas-style). First user: Dalil
(`~/Developer/extrode.com/dalil`, its M2 "Columns" milestone waits on this). Plan `017-plan.md`, tasks `017-tasks.md`.
The in-house bar to beat on load and sort is Flat's grid (Avalonia on DuckDB, doc 020 §1).

## Problem
Lawh's only many-row control is `UiList` (spec 011 R8): one column, a pooled node per visible row. Dalil's details
list needs aligned, sized, sortable columns; the research shows that a view per cell (NSTableView: 101 dropped frames
on a 1M-row drag) cannot keep up, and that a grid drawing the visible cells straight into one surface, with no
per-cell objects, held every frame at 1M and 10M rows. Lawh has the parts (own text shaping, display list, damage,
scroll bars, `canvas`, tasks on the compute pool) but no grid.

## Goals
- A `table` control that draws 1M × 30 (and 10M) rows at the frame rate of the best measured grid, with no per-row
  or per-cell cost beyond the visible window.
- Everything Dalil's details list needs (below), on macOS first, through the same draw path on Linux later.
- Native-grade behavior: keys, selection, copy, editing, RTL and VoiceOver judged against NSTableView; speed judged
  against the best of the CoreText prototype, egui and Glide Data Grid.
- Headless-first: data, order and filtering stay in the app; the grid is a view over an `ICells` source.
- **Instant sort**: people sort all the time while browsing files. A sort of 1M rows by a key seen before is drawn in
  the next frame; a new key within 100 ms (R44).
- **Rows before the load ends**: a 1M-row listing draws its first rows while it still streams in, and both the first
  frame and the full load beat Flat's, cold and warm (R50).
- **Rename in the grid**: one name in place (Return, F2), many at once with a live preview column (R51–R53).

## Non-goals
- A spreadsheet: no formulas, no cell references, no fill handle, no merged cells; pivots.
- **v2, explicitly not in this spec** (each its own later spec or task list):
  - variable row heights (v1 rows are uniform: O(1) row lookup; group rows, R27, share the height);
  - wrapping cell text (v1 is one line with an ellipsis, R7);
  - tree and outline rows (Dalil's tree view is a separate M3 control);
  - a summary or totals row;
  - images, checkboxes, buttons and progress inside cells (the `CellStyle` hook leaves room for a cell kind); v1 has
    only the three drawn decorations of R54 (an icon glyph, a proportional bar, colour dots);
  - styled spans inside one cell (a coloured git letter or a path chip after a name, a highlighted diff in a
    proposed name): v1 gives each its own column or a whole-cell look;
  - row drag and drop (Dalil's drag and drop is its own M3 item);
  - find in the grid (v1 has only type-select, R15);
  - undo of edits and pastes (the app owns the data and its undo, as Dalil's operation log does);
  - print.
- Per-cell nodes, and any API that hands rows over as objects.
- Owning the data: the grid never copies, sorts or filters the app's values.
- Linux, Windows and their parity twins (later phases; listed in "Parity").

## Who uses it
### Dalil (first)
- D1 As a Dalil user I see a folder's entries in columns (name, size, kind, modified) with aligned, sized columns and
  numbers on the end edge, and I resize and reorder the columns by dragging their headers.
- D2 I click a header to sort by that column and again to reverse it; the header shows the direction. The rows are
  re-sorted in the next frame, even in a 1M-entry search result, and folders stay on top either way.
- D3 I type in the filter field and the list narrows on each key, without a dropped frame, on a 1M-entry search
  result.
- D4 I select with click, ⇧-click, ⌘-click, ⌘A and the arrows, ⇧-arrows extending; Return opens; the selection
  survives a sort.
- D5 I press Return or F2 on a selected entry (or click its name once more) and rename it in place: Return commits,
  Esc cancels, the name without its extension is selected first; Tab commits and renames the next entry.
- D6 I see Arabic names joined and in the right order, and with the window in Arabic the whole grid mirrors.
- D7 I group by kind or size and see a header row per group.
- D8 I copy the selection and paste it as tab-separated text into a spreadsheet or a text editor.
- D9 With VoiceOver I hear the table's size, the column headers and each cell as I move with the arrows.
- D10 I select many entries and press ⌘⇧R: a "New name" column appears beside Name and shows each proposed name as
  I type a find and replace, a template with a counter, or a case change; changed, unchanged and conflicting names
  look different; I can edit one proposed name by hand; Apply renames them all as one undo step.
- D11 I open a folder or a search with a million entries and see the first ones at once; the list fills in as the
  rest arrives, without moving the rows I am looking at.
- D12 Each name has its file icon and tag dots; the size column has a bar showing the size against the largest;
  hidden and cut entries are dimmed.
- D13 I change the row density or font size and the row at the top stays at the top.
### Others
- U1 An app developer binds a 10M-row columnar dataset with one interface and no row objects.
- U2 A spreadsheet-like tool selects cells, ranges, whole rows and columns, several ranges at once, and edits cells.
- U3 A theme author styles the header, rows, selection and grid lines in Lawh CSS, light and dark.

## Data source (API sketch)
Names are a sketch; the shapes are binding. One method per question; the kit calls them on the UI thread only.

```
/// Where a grid's cells come from. `grid` lets one app object serve several grids. Rows and columns here are
/// *view* indices: the app applies its own sort and filter (R18) and answers for the order it shows.
public interface ICells {
    i64 rowCount(NodeId grid)
    i64 columnCount(NodeId grid)              // model columns; the grid keeps their display order (R9)
    string text(NodeId grid, i64 row, i64 col)  // the shown text; asked only for cells entering the window (R5)
    CellStyle style(NodeId grid, i64 row, i64 col)  // optional; default CellStyle.plain (R24)
    bool editable(NodeId grid, i64 row, i64 col)    // optional; default false (R21)
    RowKind rowKind(NodeId grid, i64 row)       // optional; default .data; .group for a section header (R27)
}

public struct CellStyle { i32 look = 0; Align align = .column }   // look: an id from ui.cellLook(grid, "negative")

public struct GridColumn {                     // the column model, set by the app, changed by the user (R9, R10)
    Text title; f64 width; f64 minWidth = 24.0; ColumnKind kind = .text   // .text | .number (end-aligned)
    bool visible = true; SortMark sort = .none  // .none | .ascending | .descending, shown only (R18)
    bool grow = false                           // takes the width left over (R55)
}

// Added in revision 2 (R52, R54). Both optional, asked only for rows and cells entering the window (R5).
i32 rowLook(NodeId grid, i64 row)                // in ICells; default 0; an id from ui.rowLook(grid, "proposed")
CellMarks marks(NodeId grid, i64 row, i64 col)   // in ICells; default CellMarks.none
void spans(ref this, NodeId grid, i64 row, i64 col, to ref List<CellSpan> found)  // in ICells (T13a); default none
public struct CellSpan { i64 start; i64 end; SpanLook look }   // bytes of the text; .match | .strong | .danger
public struct CellMarks {
    i32 icon = -1          // a glyph id from ui.gridIcon(grid, font:, glyph:), drawn before the text (R54)
    f64 bar = -1.0         // 0..1: a fill behind the cell from the end edge, as wide as that share (R54)
    u32 dots = 0           // up to 4 colour slots, 8 bits each: indices into ui.gridDotColors (R54)
}
```

The order helper, `kit.ui.control.GridOrder` (R19, revised by R44–R49 and R58; headless, the app calls it):
```
var o = GridOrder(rows: n, expect: m)       // pool sized by orderCacheMb (R46); expect avoids regrowth
o.setKey(col: 0, text: chunks)      // frozen GridKeyChunks: ICU sort-key bytes + u64 prefix per row (R45)
o.setKey(col: 1, i64: chunks)       // or f64:, or code: (u16, the app's rank of each code)
o.setGroup(chunks)                  // u8 per row: folders first, or a group-by bucket (R47); none by default
o.setTie(col: 0)                    // the secondary key, ascending under either direction (R47)
o.arrange(by: 1, descending: true, keep: filterBits, from: snapshot)   // snapshot: selection, anchor, active,
                                    //   edit, hover and top rows as model ids; -> a ticket, lands as an event
o.frozen(chunk)                     // a key chunk froze (R45): its rows join the order at the next tick (R48)
o.change(col, at: ids)              // keys of k rows changed: a rename (R48); `changed` is BYN5001
let v = o.view()                    // GridOrderView: rowKind, modelAt (data rows), groupAt, groupCount, viewOf
let f = o.firstScreen(by: 1, descending: true, keep: filterBits, from: snapshot, rows: k)  // decision 009,
                                    //   pending re-review: the provisional first screen (ids, its view row, count)
let st = o.sortState(col: 1)        // .idle, .firstScreen, .building(rowsPlaced), .done (decision 009)
ui.gridReorder(grid, to: result)    // R58: the new order with its remapped selection, atomically
```

For pinned group headers or packed icon groups, supply the optional `ICells.groupHeaderCount(grid)` and
`ICells.groupHeaderRow(grid, at: index)` methods. An app presenting a `GridOrder`'s arranged view forwards to
`order.headerCount()` and `order.headerRow(at: index)`. Report every header once, in increasing view-row order,
and report `.group` from `rowKind` for those rows. A zero count keeps the legacy layout. Notify the grid through
`gridReset`, `rowsChanged`, or model-column-0 `cellsChanged` when boundaries change; scrolling does not read the
index. `ui.setGridStickyGroups(grid, to: style)` picks how table-mode headers stay in view: `.pushUp` (the default,
Finder/Mail) keeps the active header on top until the next one pushes it out; `.swap` keeps it on top and replaces it
the moment the next header's top reaches it, with no push; `.off` lets headers scroll away with their rows. The style
never changes icon packing.
`control.uiGridTsvCopy(ref ui, for: grid, through: ref cells)` copies an indexed icon selection as column-0 labels,
with the same data order as the layout and no lines for headers.

Building and changing (on `Ui`, like `list`):
`ui.grid(to:, columns:, rowHeight: = from CSS)`, `ui.setColumns`, `ui.setFrozen(grid, rows:, columns:)`,
`ui.cellsChanged(grid, rows: a..<b, columns: c..<d)`, `ui.rowsChanged(grid, from:, by:)` (insert or remove, as
`UiList`), `ui.gridReset(grid)` (order or filter changed: everything new), `ui.setSelection(grid, to:)`,
`ui.focusCell`, `ui.scrollToCell`, `ui.beginEdit(grid, row:, col:)`, `ui.gridEditor(grid) -> NodeId?` (the overlaid
field, for its existing setters). The frame call is `uiFrame(ref ui, to:, through: ref cells)` as for lists.
Revision 2 adds `ICells.rowId` and `ui.gridReorder` (R58), `ui.rowLook(grid, name) -> i32`, `ui.gridIcon`, `ui.gridDotColors` (R52, R54),
`ui.setArrowsSelect(grid, on)` (R57), and `ui.setEditColumn(grid, col)` and `ui.setEditInvalid(grid, on)` (R51).
Columns in the API are model columns, as in the events: `focusCell`, `scrollToCell`, `ui.cellSelected(grid, at:)`
and a `GridSelection`'s active cell and anchor (`gridSelection`, `setSelection`); only its ranges are display columns
(a block of what the user sees). The kit converts at the boundary.

What the user did comes back as `control` events (spec 011 R7a), `source` the grid: `select`, `activate` (x row,
y col), `sort` (x model column), `columnResize`, `columnMove`, `editBegin`, `editCommit` (text, x, y), `editCancel`,
`paste` (text, x, y: the anchor), `find` (text: the type-select prefix), `copyTooLarge`, `contextMenu` (x row,
y col; −1 for the header or empty space; the pointer's window point is the event's last pointer position),
`editNext` (text, x row, y col: Tab or ⇧Tab during an edit, R51).

## Requirements
R39–R43 were added in review and R44–R58 in revision 2 (both 2026-12-18); each sits under its topic, so numbers are
not in order. Where a revision-2 requirement tightens an older one, the older one says so. Each is checked by a test named in `017-tasks.md`, headless where it can be (UiTest, spec 014), natively where it
can't. Numbers are on the reference host: MacBook Pro M1 Max, macOS 26.6, 60 Hz, window 1400 × 900 pt, the research
dataset (`cell(r, c)`, 1M × 30), release build, warm.

### Window and drawing
- R1 **O(1) nodes.** A grid is one `table` node and a fixed set of parts: five **band** nodes that each clip to
  their rect (header, frozen corner, frozen rows, frozen columns, body), two scroll bars, at most one overlaid editor
  field, and the style probes of R24. Bands that are empty (no frozen rows or columns) are present and draw nothing.
  The node count does not depend on the row or column count (L034). Why bands are nodes: the recorder keeps one
  chunk, with one clip, per node slot (`src/kit/ui/render/recorder.byn:4-12, 233-256`).
- R2 **O(1) rows.** The first visible row is `offset / rowHeight`. A frame's work (cells asked, runs recorded, AX
  elements made) is bounded by the visible rows × visible columns plus an overscan of 4 rows and 1 column, and is
  the same at 1k, 1M and 10M rows under the same script (L034).
- R3 **Virtual columns.** Column x-offsets are a prefix sum over the display order, rebuilt only when widths, order
  or visibility change; the first visible column is found by binary search on the horizontal offset.
- R4 **Frozen.** The header row is always frozen. The app freezes the first `k` view rows and the first `m` display
  columns (`setFrozen`); they stay put while the rest scrolls under them, with a divider line, on the leading side.
- R5 **Asked once.** `text` is called only for a cell entering the window; a frame with no scroll, no change
  notification and no resize calls `text` zero times and shapes nothing (L040). `cellsChanged` re-asks exactly the
  cells it names that are in the window.
- R6 **Damage, finer than a band.** Vertical scroll damages the body and frozen-column bands, not the header; a
  selection or hover change damages only the rows (`.rows`) or cells (`.cells`) whose look changed; a cell change
  damages its cell; a streaming append (R41) damages only the rows that entered the window. No pixel changes outside
  damage (L002 holds for the grid), checked with `LAWH_DAMAGE_CHECK=1`. This needs the renderer change of plan
  "Damage": today a re-recorded chunk damages its whole old and new extent (`recorder.byn:244-250`). Band-level
  damage alone would redraw the whole body, about 1,500 cells, on every hover move and arrow key.
- R7 **Truncation.** A cell's text never draws outside its cell: text wider than the cell (less padding) is cut
  at a grapheme boundary and ends in an ellipsis on its end edge, so no per-cell clip is needed; the band clips the
  partly shown edge cells. Single line only: a line break in cell text shows as a space. A column with
  `truncate: .middle` (Finder's name column) cuts in the middle instead, keeping the start and the end, the
  extension whole when it fits in the room (`quarte…al.pdf`); the ellipsis sits where the dropped glyphs did in
  visual order, so Arabic names cut the same way.
- R41 **Streaming appends.** `rowsChanged(grid, from: rowCount, by: k)` appends `k` rows: the scroll offset, the
  selection and the window's cached cells stay; only the scroll range and the rows that entered the window change.
  Appending 1,000 rows a second to a 1M-row grid drops no frame. Keeping the view pinned to the bottom is the app's
  job (`scrollToCell` after the append when it was at the end); the grid does not follow by itself. **Only for an arrival-order view** (rows
  appended at the view's end): in a sorted or filtered view, streamed rows are merged all through the view and reach
  the grid as reorders (R58), never as `rowsChanged`.

### Columns
- R8 **Resize.** Dragging a header divider resizes the column live, not below `minWidth`; each step is drawn within
  10 ms. Double-clicking the divider fits the column to the widest of the header and the cells in the window.
  `columnResize` is posted at drag end.
- R9 **Reorder.** Dragging a header moves the column; the others make room; drop posts `columnMove`. A column cannot
  be dragged across the frozen boundary. A press starts reordering after horizontal travel of at least the grid's
  drag-start distance (R60). Each step drawn within 10 ms. `col` in `ICells` stays the model column.
- R10 **Hide.** A column with `visible = false` takes no space and is not in copy, AX or navigation.

### Selection and keys
- R11 **Modes.** A grid selects `.rows` (Dalil) or `.cells`. In `.cells` mode, clicking a column header selects the
  column and clicking the row-number gutter (when shown) selects the row; in `.rows` mode a header click sorts (R18).
- R12 **Model.** The selection is an active cell, an anchor and a list of ranges (rows × columns, half-open), kept as
  ranges: ⌘A on 10M rows is one range and O(1). Click selects one; ⇧-click extends from the anchor; ⌘-click adds a
  range (`.cells`) or toggles a row (`.rows`, splitting a range); drag extends. Each change posts `select` once.
  After every change the ranges are **normalized**: sorted by row then column and adjacent or overlapping ranges
  merged, so ⌘-clicking every row of a block back in leaves one range, and equal selections have one form.
  In `.rows` mode a selection of more than `gridRangeMax` (65,536) row ranges is held as a row bitset instead (n / 8
  bytes: 125 KB at 1M), and goes back to ranges when it falls under a quarter of that.
- R39 **Context menu.** A right click (or ⌃-click) posts `contextMenu` with the row and column under the pointer.
  On a row (`.rows`) or cell (`.cells`) that is not selected it first selects that one alone, as Finder and
  NSTableView do; on a selected one it keeps the selection. ⇧F10 and the context-menu key post it for the active
  cell. The menu itself is the app's (Lawh's menu control).
- R13 **Keys** (LTR; RTL in R30). ↑↓←→ move the active cell (`.rows`: ↑↓ move the row, ←→ scroll); ⇧ extends;
  ⌘↑ ⌘↓ first and last row; ⌘← ⌘→ first and last column; Home End PageUp PageDown as `UiList`; ⌘A all; Esc collapses
  to the active cell; Return posts `activate` or begins an edit (R21); Tab and ⇧Tab move focus out of the grid,
  except while editing. Moving reveals the active cell with the least scroll, whole above the horizontal bar (the
  rows end above the bar's room when the columns scroll sideways). Held arrows repeat at the system rate
  with every repeat drawn (no dropped frame).
- R13a **Commands first.** A key chord bound to a command registered in `ui.commands` (enabled or not) is the
  command's, not the focused grid's built-in binding: ⌘↑ bound to "enclosing folder" or ⌘A to the app's select-all
  reach the app as a `command` event (or pass on, disabled) and the grid does not move. Unbound chords stay the
  grid's (R13). This narrows spec 011 R7a (a control passes on only the chords it does not use) for grids, as
  AppKit's menu key equivalents beat the table's keys.
- R14 **Bounds.** After any input and any `rowsChanged`, `gridReset` or column change, the active cell and every range
  are inside the counts, and removed rows leave the selection (L038).
- R15 **Type select.** In `.rows` mode, printable keys within 1 s of each other post `find` with the prefix so far;
  the app answers with `focusCell`. The grid does not search the data. A Space starts no prefix (R57) but extends a
  running one (within the 1 s), so "my file" can be typed.

### Copy and paste
- R16 **Copy.** ⌘C puts the selection on the clipboard as TSV (UTF-8, LF rows, tab cells) in display column order,
  hidden columns out. A cell holding a tab, LF, CR or `"` is quoted with `"` doubled, as Excel and Numbers read it.
  Several ranges copy their bounding box with unselected cells empty. Over 1M cells the grid posts `copyTooLarge`
  and copies nothing; the app decides.
- R17 **Paste.** ⌘V on a focused grid not editing posts `paste` with the clipboard text and the active cell; the kit
  gives `GridTsv.parse(text) -> List<List<string>>`, the exact inverse of R16's encoding (L037). The app writes the
  cells and calls `cellsChanged`.

### Sort and filter (decision: the app owns them)
- R18 **App-owned order.** Sort and filter state, and the order itself, belong to the app. A header click posts
  `sort`; the app sorts its index array, sets `GridColumn.sort` for the indicator and calls `gridReset`. The grid only
  draws the mark. Why: Dalil already owns `Arrangement` (sort key, descending, filter, hidden, group-by); one source
  of truth; the grid never copies or reorders data (TanStack's split of row model and view, research §Candidates).
- R19 **Kit helper.** `kit.ui.control.GridOrder` (headless) sorts and filters an index array (`i32`) over
  app-supplied columnar keys (`f64`, `i64`, or strings with a collation key), as a `kit.ui.run` task on the compute
  pool (`serveCompute`) above 100k rows, inline below.
  - **Stable, chained.** `sort(by: key, descending:, base:)` takes the current order as `base` and is stable over
    it, so a multi-key sort is one call per key, least significant first (Dalil: by name, then folders first).
  - **Buffers reused.** A `GridOrder` owns three `i32` buffers (shown, next, scratch) sized to the source, grown
    never shrunk, swapped after each result; sort, filter and remap allocate nothing per call. Bayān 0.5.x never
    frees a dropped list, so a fresh array per sort would grow memory by 4n bytes each time. The sort reads keys
    through the index (no key copy).
  - **Numbers.** Sort 1M rows on one numeric key ≤ 200 ms (≤ 2 s at 10M), off the UI thread; filter 1M rows on one
    equality ≤ 20 ms (≤ 50 ms at 10M). **Tightened by R44** for sorts: a cached key in the next frame, a fresh number
    key ≤ 100 ms at 1M and ≤ 1 s at 10M (text ≤ 150 ms and ≤ 2 s). The UI thread stays responsive meanwhile (spec 013: no handler over 12 ms) and
    a superseded sort's result is dropped (L032).
- R20 **Selection across a reorder.** `gridReset` keeps the selection by view index unless the app restores it:
  `GridOrder.remap(selection, from: old, to: new)` maps it through the two index arrays in O(n) on the compute pool
  (the inverse of `new` built in the scratch buffer); rows the filter removed leave it. Dalil's "selection survives
  a sort" uses it. **Fragmentation guard:** remap builds its result as a row bitset and converts it to normalized
  ranges (R12), keeping the bitset when that would pass `gridRangeMax`. So ⌘A on 1M rows then a 50% filter is one
  range, and the first half selected then a sort by an unrelated key is one 125 KB bitset, not 250k ranges; either
  remap takes ≤ 50 ms at 1M. A remap after a *sort* is fused into the sort's pass and costs no separate time (R49).

### Instant sort and streaming load (revision 2; doc 020; revised after review 2026-12-18)
- R44 **Instant sort, and who owns what.** On the reference host, from the header click to the drawn frame with the
  new order, selection kept (R49):

  | Case | 1M rows | 10M rows |
  |---|---|---|
  | cached key, either direction, no filter, selection empty, all or ≤ 4,096 rows (fast path, R49) | ≤ 16.7 ms | ≤ 16.7 ms |
  | cached key with a filter, group headers or a larger selection (one O(n) pass, R49) | ≤ 16.7 ms | ≤ 100 ms |
  | fresh number or code key, **first screen** (visible-first, below; decision 009, pending re-review) | ≤ 16.7 ms | ≤ 33 ms |
  | fresh text key, **first screen** (on the pool above ≈ 250k rows, decision 009) | ≤ 33 ms | ≤ 33 ms |
  | fresh number or code key, **full order** (R46, in the background) | ≤ 100 ms | ≤ 1 s |
  | fresh text key, **full order** (R46, in the background) | ≤ 150 ms | ≤ 2 s |

  **Visible-first** (decision 009, the default above `gridSyncSortRows` = 50,000 rows; **pending re-review**
  after Neon's NO-GO, answered in the decision). A fresh key's click shows the correct first screen of the new
  order at once, found by partial selection (a bounded heap of ≤ 128 entries in one sequential pass over every
  row, compared by (group ascending, key in the sort's direction, tie rank ascending); chunks are visited best
  bound first, and skipped only with no filter, no grouping and no anchor row), as a provisional reorder (R58); the
  pass runs inline only when n × the key type's measured worst-case rate is ≤ 6 ms (text by its arena rate), else
  as the first pool job. The full order is built on the compute pool, cancellable by a newer sort through a shared
  generation, never by a streaming tick, and lands as one final reorder after catching up on rows frozen
  meanwhile (R46). Where the first screen is: the anchor row (the editor's row when the editor is open, else the
  active row) keeps its screen position (revealed a third from the top if it was off screen), its exact view row
  counted in the same pass; without one, the top. The scroll fraction is not kept. Until the landing: the scroll bar shows the
  final geometry; rows past the first screen draw as placeholders ("Sorting…"), never blocking a scroll; the sort
  mark is final at once, with a progress mark after 300 ms; the selection is kept by model id, rows outside the first screen as hidden ids that
  R12's rules treat as selected (a plain click clears them, ⌘-click keeps them); keys move by view rows (moves
  onto placeholders, and a top row scrolled onto them, are kept by view row and resolve at the landing);
  type-select, copy and drag wait for the landing; accessibility keeps the row count, gives a placeholder row's
  primary cell the value "Sorting" (its other cells empty), and announces "Sorted by <column>" at the landing only
  if the busy mark showed or the AX focus touched a pending row. At or under the threshold, or when the full build is measured under 6 ms, the sort is inline and
  synchronous (no placeholders, no flash). The first-screen exception: text whose 8-byte prefix lane can't decide
  (most names sharing more than 8 key bytes) needs an arena compare per row, ≈ 25 ms at 1M and ≈ 0.15 s at 10M.
  So the full-order rows, including R46's stated worst case (≈ 180 ms at 1M, ≈ 2.1 s at 10M), only delay the
  background finish, which the owner accepts.

  During a full build the UI handles every event (spec 013: no handler over 12 ms) and draws the first screen. The
  10M rows are kept from the first draft only with the arithmetic of the plan's "Build" (about 0.3–0.4 s of memory
  traffic for a number key at 10M, ×2 for Bayān), and are re-set by T8b's headless numbers before any gate; the
  text row is the research prototype's 1.8 s at 10M (doc 015), not better. Flat copies its whole table per sort
  (doc 020 §1); nothing here copies a value.
  **Ownership.** The `table` control still only draws view rows (R18). **Dalil** owns its rows, their key chunks
  (R45; it fills them as rows are read, with the kit's key builders), its `Arrangement` and its mapping to
  `GridOrder` calls (key, direction, folders first or group-by as the group code, the filter as a bitset), its
  rename planner and executor (R53), and its old `arranged()` as an oracle for ASCII names. **`GridOrder`** (kit)
  owns the orders: key builders (R45), the column cache and buffer pool (R46), groups and ties (R47), upkeep on
  append and key change (R48), the arrange pass and its view adapter (R49), and the compute-pool jobs. It holds no
  value: only `i32` positions, `u64` work lanes, bitsets, and read-only access to the app's frozen key chunks.
- R45 **Keys: typed, chunked, frozen, collated once.**
  - **Types.** `i64` (sizes, times), `f64` (mapped to an order-preserving `u64`), `code` (`u16` with the app's rank
    per code: kind), **text** (sort-key bytes in an arena with `i32` offsets, plus the key's first 8 bytes as a `u64`
    prefix).
  - **Chunks** (review point 5: a growing `List` cannot be shared with compute workers while the app appends). Keys
    live in chunks of at most 65,536 rows. The chunk being filled is the app's own; it is **frozen** (made
    immutable and shared, never written again) when full, at each 100 ms merge tick while rows stream (so a slow
    stream still shows its rows within 100 ms), and when the stream ends. Pool jobs read only frozen chunks; rows
    not yet frozen are not in a sorted view until the next tick (an arrival-order view shows them at once, R41).
    Small chunks frozen at ticks are coalesced, on the pool, into one chunk per 4,096-row block once the block is
    full; the small ones are then abandoned (Bayān 0.5.6 frees nothing), at most once per slowly streamed row's
    key, never on a fast stream (chunks fill between ticks). A row's chunk is found in O(1): a table per 4,096-row
    block gives its chunk; only the last, unfilled block may need a short forward probe. Each job gets a snapshot
    of the chunk handles (≤ 2,500 at 10M; the only per-job allocation). T8a first confirms that Bayān 0.5.6 lets a
    frozen list cross to the compute pool (BYN2780); if it can't, chunks become fixed-size shared buffers made
    once and filled before sharing.
  - **Collation (review point 6; decision).** Text keys are **ICU sort keys** (`ucol_getSortKey`) from the system's
    ICU (`libicucore` on macOS; `libicu` on Linux; `icu.dll` on Windows 10 1903+), with the user's sort locale,
    `UCOL_NUMERIC_COLLATION` on, strength **secondary** (case-insensitive, accent-sensitive, width-insensitive),
    then a `0x01` byte and the name's NFC UTF-8 bytes so the order is total. Why ICU: it is the only option that
    gives byte keys (sorting by `memcmp` and radix, R46) with Unicode-wide collation, on every OS Lawh targets, from
    the OS; CFString has compare only (no key), so CFString-derived keys would be ranks from a comparison sort,
    about 20M `CFStringCompare` FFI calls at 1M (seconds) and O(log n) calls per appended row; ASCII folding (the
    first draft, and Dalil's `naturalCompare`) sorts "Éclair" after "zebra", separates أحمد from احمد, and reads
    Arabic-Indic digits as text. With ICU: É sorts with E, hamza-on-alef forms are a secondary difference so they
    sit together, digits of every script compare by value. Cost: one `ucol_getSortKey` per row on arrival (UTF-16
    from a reused buffer, no string kept), ≤ 1 µs a name. Key size (third review, point 3): the ICU part about
    1.5–2× the name's UTF-8 at secondary strength, plus the `0x01` byte and the NFC name itself, so about 2.5–3×
    the name in all (51–61 bytes for a 20-byte name); with the 4-byte offset and the 8-byte prefix, 63–73 bytes a
    row: ≈ 63–73 MB for 1M names of 20 bytes, ≈ 0.63–0.73 GB at 10M (T8a measures), the app's memory (R37).
  - **Where v1 differs from Finder** (`localizedStandardCompare:`): Finder's exact options (punctuation and space
    weights, its own ICU version and tailoring) are not public, so equality is not claimed. T8a's parity tool sorts
    a corpus (Latin with accents, Arabic with hamza forms and Arabic-Indic digits, CJK, emoji, punctuation, digit
    runs with leading zeros) with both and records every difference in `benchmarks/reports/`; the owner decides
    whether any needs a tailoring. Known before measuring: ICU sorts punctuation as non-ignorable by default.
  - **Risk.** Apple ships no ICU headers in the SDK, and `libicucore` is not documented public API (used by many
    apps through their own declarations; Bayān's FFI does the same). Fallback: CFString ranks built on the pool
    after the load, slower to first sort (plan, Risks).
  - Keys agree with `ucol_strcoll` under the same attributes and are total (L054).
  - **Two orders (owner, 2026-12-19).** `GridSortOrder.lawh` (default) is the ICU order above, the same on every
    OS, with ties broken lowercase first and shorter digit runs first so it agrees with Finder where Finder is sane.
    `GridSortOrder.system` matches the platform's file manager instead: `localizedStandardCompare:` (macOS),
    `StrCmpLogicalW` (Windows), `g_utf8_collate_key_for_filename` (GTK). Keys for `.system` are ranks from one
    comparison sort per frozen chunk, merged (slower; R46 still holds). The app exposes the choice as a setting.
    Evidence: `docs/assets/research/sort-order-2026-12-19/`.
- R46 **Column cache in a fixed buffer pool.**
  - **What a cached column holds.** `asc`: its ascending order (`i32` per row) by (group, key, tie rank); `runs`: one
    bit per row, set where a new (group, key) starts; optionally `desc`, the descending order, when that column
    has ties and a slab is free. 4.125 bytes a row, 8.125 with `desc` (review point 4): 8.1 MB per column at 1M,
    81 MB at 10M.
  - **Pool (review point 4: Bayān 0.5.6 never frees a dropped list).** All `asc` and `desc` arrays are slabs of a
    pool made once with `orderCacheMb / (4.125 × capacity)` slabs, never dropped: evicting a column or dropping a
    `desc` returns its slab to the pool's free list. Default `orderCacheMb` = 64 MB: 15 slabs of
    4.125 MB at 1M (all four Dalil columns in both directions use 8), **1 slab at 10M** (the shown column only; a
    reversal with ties then runs R49's pass into `next` instead of a cached `desc`). Apps that sort 10M rows by several keys raise it
    (each slab 41 MB). Capacity grows by doubling as rows stream in; each growth re-makes the pool once, so the
    abandoned memory is bounded by the final size (a geometric sum), and an app that passes the expected count
    (`GridOrder(rows:, expect:)`) pays none.
  - **Build** (fresh key; plan "Build", review point 2; third review points 1 and 2). The order is (group, key, tie
    rank). The **group is never packed** into the `u64` (a `u8` group plus a 64-bit number or an 8-byte text prefix
    is 72 bits): a **sequential** pass over rows (no gather) writes each row into its group's segment of the work
    lane (a counting pass over the `u8` group codes first; ≤ 256 write streams, 2 under "folders first"), so the
    group is the outermost partition and no later pass can undo it. In a segment each row is one `u64`,
    `(key bits | tie rank)` when they fit in 64 bits (narrow), else the full key or text prefix with the rank in an
    `i32` lane beside it (wide: text, wide numbers); the wide rank lane is the destination slab's own `asc`
    array, so it costs no memory. Each segment is sorted by an in-place MSD pass on its top active byte, then each
    bucket (≤ 64k rows, in cache) by LSD on the rest, the rank included, skipping bytes with one value; values are
    unique (the rank is in them), so the order is fully defined without stability. One gather at the end maps
    ranks to rows (in place in the slab on the wide path). Text: the pack reads the 8 key bytes after the
    column's common key prefix (its length kept per chunk at freeze, as min and max are), so names that all share
    a long prefix cost one sequential arena read; a run of equal 8-byte values over 64k rows recurses: in-place MSD
    on its next 8 arena bytes, skipping bytes the whole run shares, until each run is ≤ 64k rows; such a run is
    ordered by arena bytes, then rank, in the bucket scratch (≤ 64k × 12 B = 768 KB); a run whose keys all ended
    (equal names) is ordered by rank alone, by the same MSD-then-LSD on the rank lane. No step's scratch grows with
    a run. Scratch: the work lane, 8 B a row, plus 1 MB of bucket scratch; R19's `scratch` is not used by builds.
    Worst cases for R44 (arithmetic, T8b measures both): every name sharing a 20-byte prefix costs one extra
    sequential arena read, ≈ 135 ms at 1M and ≈ 1.6 s at 10M, inside R44; a run of all but a few rows sharing ~24
    key bytes past the column's common prefix (the skip then can't apply) costs three random arena reads per row,
    ≈ 180 ms at 1M and ≈ 2.1 s at 10M, **over R44's text row**, stated here and not budgeted.
  - **Tie rank.** `GridOrder` keeps `tieRank` (`i32` per row: each row's position in the tie column's order), the
    rank used by builds and by R48's merges (review point 4). 4 B a row.
  - Builds run on the compute pool, one job per column; after a listing completes, name, modified and size are built
    in the background in that order while slabs are free.
  - **Visible-first** (decision 009, pending re-review): a fresh build after a click is preceded by R44's
    first-screen pass (inline or the first pool job by measured rate). It sorts the frozen rows at the click (n₀);
    while a listing streams, R48's ticks do not cancel it and do not reorder that column, the tie column's slab its
    ranks were packed against stays pinned until its gather, and key changes are queued; when it ends, one R48
    merge adds the chunks frozen since n₀ and the queued changes, then the final reorder lands (L055). `tieRank`
    is never rewritten while it is read: no tie merge (tick or rename) starts while a first-screen pass or a pack
    runs, those wait for a tie merge in flight, and n₀ (the rows in the tie column's order) is fixed when the pack
    starts; no memory, at most ≈ 10 ms at 1M and ≈ 0.1 s at 10M of delay while streaming (decision 009, second
    re-review). The build job shares `GridOrder`'s sort generation
    (`Arc<Atomic<i64>>`, as `TaskProgress` is shared) and returns null when it changed, checked every 64k rows and
    per bucket, so a newer sort waits ≤ ~1 ms for the pool; it reports rows placed through `TaskProgress`. A
    reversal of the column being built does not cancel it (one `asc` serves both directions, R47); its view-row
    holds are dropped (R58).
- R47 **Groups and a stable secondary key.** The order is (group code, key, tie rank). The group code is the app's
  (`u8` per row: folders before files under "folders first", or the group-by bucket, R27), kept in its order under
  either direction, as Dalil's `comesBefore` does (`entry.byn:22-32`). The tie key (Dalil: the name; rows from
  several folders: the path) stays **ascending under either direction**; the tie column's own tie is the row id, so
  the order is total. Reversal: with no ties in a group (names in one folder), the view walks `asc` backward within
  each group, O(1) per row; with ties, R49's pass emits the runs in reverse, each run forward, or the cached `desc`
  is used.
  *Note (2026-12-21, asks-audit row 7):* `gridKeyCells(ref order, from: ref cells, for: grid, by: col, through: ref
  collator, to: ref keep)` builds this composite key from an app's `ICells` in one call: `ICells.sortGroup` (default
  0) is the group code, column `col`'s `text` under the collator the key (`GridCollator.open(locale, natural:,
  caseless:)`, both on by default), the NFC name and the row id the tie, and `ICells.includes` (default true) the
  `keep` bit for hidden files and a filter. A key, not a comparator: a closure cannot cross to the compute pool, and
  the cached orders, merges and L056's identity mapping work unchanged.
- R48 **Incremental upkeep.**
  - **Append.** Each time a key chunk freezes, its rows are sorted alone (R46 build, k rows) into a pending run per
    column; at most every 100 ms the tie column merges first (O(n + k) on the pool), `tieRank` is rewritten from it,
    then the shown column merges by (group, key, tie rank). Existing rows keep their relative order in every merge,
    so the ranks stay consistent. Other columns merge when next shown or when pending passes n/8. Each merge of the
    shown column is a **reorder** of the view (R58), never `rowsChanged`.
    While the shown column is being built (visible-first, R46; decision 009, pending re-review), its merges wait
    and its pending run grows; the build's end merges it once, before the final reorder. The tie column still
    merges on its ticks, except while a first-screen pass or the build's pack reads `tieRank` (R46); the slab it
    replaces stays pinned for the running build.
  - **Key change** (a rename, a size change from file watching): the k rows are dropped in one compaction pass,
    sorted alone and merged: O(n + k log k), ≤ 10 ms for k ≤ 10,000 at 1M on the shown column; other columns are
    marked stale and rebuilt in the background (their slabs kept). A rename changes the tie rank: `tieRank` is
    rewritten after the tie column's merge, and other columns' touched runs (found through `runs`) are re-sorted.
    A key change is also a reorder (R58).
  - The kept order always equals a fresh sort of the current frozen keys (L055).
- R49 **Arrange: an O(1) fast path, else one pass; a view adapter.** `arrange(by:, descending:, keep:, selection:)`:
  - **Fast path, O(1) in n:** no filter, no group headers, and a selection that is empty, all, or ≤ 4,096 rows: the
    shown order *is* the column's slab (`asc`, `desc`, or `asc` walked backward); nothing is copied. Each selected
    row's new place is found by binary search on (group, key, tie rank) in the slab: O(k log n).
  - **Otherwise one sequential pass** over the slab (forward, backward or run-reversed) into `next`: tests the
    filter bitset, writes the group header rows, and turns the selection (held for the pass as a model-row bitset)
    into the new view selection. ≤ 6 ms at 1M (inline up to 1M, a pool job above), leaving the frame's ≤ 8 ms for
    new cells (R35).
  - **Identity carried through** (review point 1): with the selection, the pass (or the fast path) maps the anchor,
    the active row, the editor's row, the hovered row and the top visible row from their **model ids** before to
    their view rows after. Rows a filter removed leave the selection; an editor whose row was filtered out is
    cancelled (R23).
  - **View adapter** (review point 7). `GridOrderView` answers `rowKind(viewRow)` (`.data` or `.group`, the value
    `ICells.rowKind` returns, `grid.byn:25-26`), `modelAt(viewRow)` for data rows only, `groupAt(viewRow)` and
    `groupCount(g)` for headers, and `viewOf(modelRow)`. No negative ids: a group header is a row kind, not a model
    row.
- R58 **Reorders are atomic and keep identity** (review point 1, CRITICAL). A sorted merge (R48) inserts rows all
  through the view, so `rowsChanged(from: rowCount, by: k)` (R41) is correct **only for an arrival-order view**. Any
  other change of order (sort, reversal, filter, streamed merge, key change) reaches the grid as one call between
  frames: `ui.gridReorder(grid, to: GridReorder { rowCount, selection, anchor, active, editRow, hoverRow, topRow,
  topOffset })`, all in the new view's rows, from R49. Nothing of the old view survives it by index:
  - the window cache keys its cells by `ICells.rowId(grid, row)` (new, optional; default the view row; Dalil:
    `modelAt`), so rows still in the window keep their shaped text and only entering ids are asked (R5);
  - the editor stays on its file, with its text, caret and marked text (R23); a ⇧-click after the reorder extends
    from the anchor's file to the clicked one in the current order;
  - **generations:** a pass computed on the pool from a snapshot carries its **selection** generation; its
    selection is applied only if the grid's selection has not changed since; otherwise only the selection remap
    re-runs with the current selection (≤ 3 ms at 1M; the order is reused), so a click made while a merge was in
    flight is never undone;
  - **current state at apply** (third review, point 4): the anchor, the active row, the editor's row and the top
    visible row (with its offset) are never taken from the snapshot: at apply each is mapped from the grid's
    **current** model id through the result's `viewOf` (binary search in the slab on the fast path; on a pass,
    the model-to-view inverse the pass leaves in R19's `scratch`), and the hovered row is hit-tested again from
    the pointer. A scroll, or an editor opened, committed or cancelled, while a merge is in flight therefore
    survives it; scrolling does not bump the generation, so a user scrolling through a streamed 10M load still
    sees every merge;
  - the top visible row keeps its screen position (R50) unless the view was at the top untouched;
  - **provisional reorders** (decision 009, pending re-review): a visible-first sort lands twice, its first screen
    as a reorder whose rows outside the known range are `RowKind.pending` (placeholders; `ICells` is not asked for
    them), then the full order as a final reorder. Both map the current anchor, active, editor and top rows by
    model id as above; a top row (with its offset), active row or anchor on a pending row has no model id and is
    kept by view row; selections and key moves made on pending rows are held as view rows and resolved to model
    ids at the final landing; pre-sort selected rows outside the first screen are held as hidden model ids, cleared
    by a plain click and kept by ⌘-click (R12). A reversal during the build drops every view-row hold (they name
    old-direction positions), keeps model-id and hidden-id selections, and recomputes the first screen from the
    anchor row, else the top.
  Test (T10c): 1M rows streamed in 100 shuffled batches into a name-sorted view; three files selected, one being
  renamed in the editor with typed text, the anchor on a fourth; after every merge the selected, anchor, active and
  editor **model ids** are unchanged, the editor's text and caret are unchanged, and a ⇧-click selects exactly the
  rows between the anchor's and the clicked file in a reference sort. With a pool result held back between its
  pass and its application (third review, point 4): a scroll of 500 rows, an editor opened on another file, and
  an edit cancelled, each made in the gap; after the apply the top visible row is the model id scrolled to, at
  its screen position, the editor is open on the file it was opened on (closed after the cancel), and the hovered
  row is the one under the pointer. L056 states it for every reorder.
- R50 **Streaming load: rows on screen before the load ends.** A listing arrives in batches; in an arrival-order view
  through `rowsChanged` (R41), in a sorted view through R48's merges and R58's reorders.
  - **First rows:** the first frame with rows is drawn ≤ 50 ms after the first batch (≥ 1 screen of rows) reaches
    the app: in a sorted view the first chunk is frozen early for it (R45), sorted alone (≤ 2 ms for 64k rows) and
    shown.
  - **While streaming** the order is provisional, reordered at most every 100 ms; the top visible row stays at its
    screen position (R58) unless the view is at the top and untouched, as Finder fills a window. Selection, edits,
    scrolling and sorting all work meanwhile.
  - **Against Flat, on the same file and machine** (doc 020 §1; Flat draws nothing until its import ends): the
    1,004,894 × 28 sample CSV (255 MB), read by the demo's streaming reader (T3a), versus Flat's release build with
    its parse cache cleared (cold) and present (warm):
    - `first_rows_ms` ≤ 150 ms cold and ≤ 50 ms warm: under Flat's whole load, 0.92 s cold
      (`001-plan.md:106`) and 300–400 ms warm (owner);
    - `full_load_ms` (all rows in, the shown column merged, the grid idle) below Flat's measured cold and warm load
      (target ≤ 0.8 s cold, ≤ 250 ms warm);
    - `sort_after_load_ms`: the first sort by name, modified or size after `full_load_ms` meets R44's cached row.
    Cold means the OS file cache purged (`purge`) and the app not running, for both. Flat's own numbers come from a
    Windows machine; T16a measures it on the reference host before the bar is set.

### Editing
- R21 **Inline editor.** One Lawh `textField` (spec 011 R6: a `UiField` around `TextField`, both unchanged) is
  overlaid on the cell, with the cell's font, padding and alignment. v1 reuses `UiField` as it is; it does not wait
  for a shared text view or field editor. When spec 018 moves `UiField` onto the text view's `.singleLine` mode (018 R32, T24–T25), the
  editor moves with it through the same `UiField` API; this spec's editor tests are that task's acceptance. It begins on Return (`.rows`), on typing a printable key or Return (`.cells`),
  on double-click, or by `beginEdit`, only where `editable` is true. In `.rows` mode F2 and a second click also
  begin it (R51). `editBegin` lets the app set the field's
  selection (Dalil: the name without its extension).
- R22 **Commit and cancel.** Return commits and keeps the active cell (`.rows`) or moves down (`.cells`); Tab commits
  and moves right; clicking elsewhere commits; Esc cancels. Commit posts `editCommit`; the app writes and calls
  `cellsChanged`, or calls `refuseEdit` to have the editor back with its text, caret and undo. Cancel changes nothing and returns focus to the cell (L042).
  Commit to drawn frame ≤ 10 ms.
- R23 **Editor lifetime.** The editor moves with its cell on vertical and horizontal scroll, every frame, clipped to
  the body band; scrolled out of view it stays live and keeps its text, caret and marked text. When its row is
  removed (`rowsChanged` over it, or `gridReset` without the row) the edit is cancelled (`editCancel`) and focus
  returns to the grid; when rows before it are inserted or removed, it follows its row. IME, dead keys and bidi input
  work as in any Lawh field (spec 015).

### Rename (revision 2; doc 020 §3)
- R51 **Inline rename, as Finder.** In `.rows` mode an edit of the row's *edit column* (`ui.setEditColumn`, Dalil: Name)
  begins on Return, on F2, or on a second click on that cell of the only selected row after the double-click time
  and before 1.5 s, with the pointer still (Finder's rule; a double click activates instead). `editBegin` lets the
  app select the stem (have). Return commits and keeps the row; Esc cancels (L042); **Tab and ⇧Tab commit and post
  `editNext`**, and the app begins the next or previous row's edit with `beginEdit` (Finder's Tab-to-next-name), so
  a run of renames needs no mouse. A refused commit (`ui.refuseEdit`) brings the editor back with its text
  and the class `invalid` until the next change.
  Commit to drawn frame ≤ 10 ms (R22) **including** the re-sort of the renamed row when the grid is sorted by name
  (R48, R58): the row moves to its new place and stays selected and revealed.
- R51a **Several rows at once.** `ui.beginEdits(grid, at: rows, for: col)` opens a field on each row (256 at most), each
  with its own selected range. What is typed, deleted, pasted and undone goes to all, each at its own caret; copying
  gives a line per row, and pasting as many lines gives each row its own. `ui.insertEdits` inserts a text per row
  (a counter). `ui.editTexts` gives every row's text, after a commit too. One commit, refusal or cancel is for all.
- R52 **Preview column and proposed looks (grid APIs for batch rename).** Nothing here is rename-specific; it is
  what a live preview over a large selection needs:
  - **A column the app adds and removes** with `setColumns` (Dalil: "New name" after Name), whose cells the app
    computes on demand in `text`: the grid asks only for window cells (R5), so a preview over 1M selected rows costs
    one window of work per keystroke.
  - **Column-wide change in O(window):** `cellsChanged(grid, rows: 0..<rowCount, columns: c..<c+1)` re-asks only
    that column's window cells and damages only them; it never walks the row range.
  - **Row looks:** the optional `ICells.rowLook` gives each row a look id from `ui.rowLook(grid, "proposed")`, styled
    as `::part(row-proposed)` (one part name, as R24's cell looks), and cell looks style one cell
    (`::part(cell-conflict)`). The kit sheet defines `proposed` (the new name in the accent colour), `unchanged`
    (dim), `conflict` (error colour), `hidden` (opacity 0.5, Finder's hidden files) and `cut` (opacity 0.42, decision 015
    6d: a ghost fainter than hidden, as Explorer's cut items, so a pending move never reads as a hidden file).
    A row look's opacity fades the row's text and fill, not its selection or grid lines (Finder's cut items).
  - **Styled spans** (T13a, Dalil's ask): the optional `ICells.spans` marks byte ranges of a cell's text `match`
    (bold, accent: a find or filter hit), `strong` (bold) or `danger`, styled as `::part(span-<look>)`. The style goes
    by each glyph's source bytes, so a span holds through bidi reordering and an ellipsis cut. On a selected row a
    span keeps its weight and takes the selection's text colour.
  - **Hand edits** in the preview column are ordinary edits (R21, `editable` true there); the app keeps them as
    overrides.
  - **Only the affected rows**, when the app asks: a filter by the selection's bitset through `GridOrder` (R49),
    undone when the preview closes, with the selection and scroll restored.
- R53 **Batch rename (Dalil, on R51 and R52): acceptance, and safety on APFS** (revised after review, point 3).
  ⌘⇧R over the selection (or every file of the folder when at most one is selected, as the prototype): find and
  replace with optional regex, prefix, suffix, a template with `{name}` `{n}` `{ext}` `{date}`, counter start and
  width, case modes, through Dalil's `RenamePlan`. Grid side: each keystroke in the rename fields is drawn within one
  frame at any selection size (preview cells of the window only, R52); the conflict check runs on the compute pool,
  ≤ 100 ms at 1M selected, and re-asks only the preview column; Apply ends with the new names' keys changed and one
  reorder (R48, R58): ≤ 100 ms from the last rename to the drawn frame at k = 10,000 of 1M.
  Safety rules, **all Dalil's** (Lawh's library has no file system access, spec R8; Lawh's part is R52's preview
  column and the `conflict` / `unchanged` looks). Today Dalil checks then renames with `Fs.rename`
  (`dalil/src/ops/real-disk.byn:35-40`), which replaces an existing target, and its planner folds ASCII case only
  (`dalil/src/rename/plan.byn:39-41`):
  1. **Name identity.** Two names are the same file name when their *name keys* match: NFC-normalized (APFS is
     normalization-insensitive and -preserving; HFS+ stores NFD), and case-folded with Unicode full case folding when
     the volume is case-insensitive (asked per volume: `VOL_CAP_FMT_CASE_SENSITIVE`), never by ASCII alone.
  2. **Conflicts against the whole folder.** A proposed name conflicts if its name key equals: another proposed name;
     or the key of any entry in the folder (hidden and unselected ones included, read fresh at Apply) that is not
     itself being renamed away in this batch. A rename whose new key equals its own old key (case-only, or
     NFC/NFD-only) is **not** a conflict: it is the file itself.
  3. **Invalid names**, flagged in the preview: empty, `.` or `..`, containing `/` or NUL, over **255 UTF-8 bytes**
     (APFS's limit) or, on HFS+, over 255 UTF-16 units; `:` is shown as `/` by Finder and is flagged as a warning.
  4. **Never overwrite.** Every rename is exclusive: `renameatx_np(dirfd, old, dirfd, new, RENAME_EXCL)` relative to
     one open descriptor of the folder (so a moved or replaced folder can't redirect it); `EEXIST` is a conflict
     found late, never an overwrite. (Linux: `renameat2(… RENAME_NOREPLACE)`; Windows: `MoveFileExW` without
     `MOVEFILE_REPLACE_EXISTING`.) A Bayān std ask: these calls are not in std today.
  5. **Case-only and normalization-only renames** go through a temporary name (`old → .dalil-<id>-<n> → new`, both
     exclusive), because an exclusive rename onto a name that resolves to the same file fails, and a plain rename
     would give up rule 4.
  6. **Chains and swaps.** The renames form a graph (an edge where a new key is another selected file's old key).
     Dalil runs them in topological order (a file's target is vacated first); each cycle (a ↔ b, a → b → c → a) is
     broken by moving one member to a temporary name first (`RENAME_SWAP` may do a 2-cycle in one atomic call;
     optional).
  7. **Check at Apply, not only at preview** (time of check to time of use). Before the first rename, every source is
     re-checked by `fstatat` on the folder's descriptor (same device, inode and modification time as the preview
     saw); a mismatch stops the batch before anything changes, and the preview is refreshed. Folder changes seen by
     file watching while the preview is open re-run the conflict check. Rule 4 still guards the gap after the check.
  8. **Partial failure: roll back.** Before the first rename Dalil writes the plan (all steps, temporary names
     included) to its operation log. On a failure it undoes the steps done, newest first, each exclusive; the batch
     is all or nothing from the user's side. If a rollback step fails too (the disk changed under it), Dalil stops,
     keeps what is done, and shows the list of files left renamed and any temporary names left behind; the log
     records exactly the steps that took effect, so **Undo** reverses exactly them. A crash mid-batch is finished or
     rolled back from the log at the next launch.
  9. **One undo step** for a committed batch: the log entry lists the final (old, new) pairs; undo is the same
     algorithm in reverse (rules 2–8 apply to it).
  Tests (Dalil's, with its fake disk plus a real APFS volume in a disk image, case-insensitive and case-sensitive):
  a swap a ↔ b; a 3-cycle; `photo.JPG → photo.jpg`; `é` NFC to NFD; a target that appears between preview and
  Apply (`EEXIST`, nothing overwritten, batch rolled back); a 256-byte name; an unselected sibling with the proposed
  name; a failure at step 500 of 1,000 rolled back to the start.

### Look
- R24 **Theming through Lawh CSS.** The grid's look comes from the sheet: `table` and its parts
  `::part(header)`, `::part(header-cell)`, `::part(row)`, `::part(row-alt)`, `::part(cell)`, `::part(group)`,
  `::part(gutter)`, `::part(divider)`, `::part(sort-mark)`, `::part(active)`, with `:focus`, `:selected` and
  `:hover`, and app looks as their own hyphenated part names: `table::part(cell-negative)` (v1: one part name per
  selector, as `css/selectors.byn` parses today; a cell with a look matches `cell` and `cell-<look>`). Properties: color, background-color,
  font, padding, border colors and widths (grid lines), `block-size` of `::part(row)` (the row height), and, added in
  revision 2, `opacity` (row and cell looks), `border-radius` and `margin-inline` of `::part(row)` and its selection
  (the prototypes' rounded, inset highlight). Styles are
  resolved once per (part, state, look) combination and when the sheet or theme changes, never per cell. An
  unsupported property on a grid part is a diagnostic (L012).
  **Built (T13 part 1, 2026-12-20):** hidden probe parts under the `table` node (`display: none`), read
  each frame (`uiGridLookRead`; a change repaints the bands whole): `::part(row)` (background-color: the row fill;
  color: the cell text; `border-block-end-width` > 0: the row lines, in `border-color`), `::part(row-alt)`
  (background-color: the stripes; transparent: none), `::part(cell)` (`border-inline-end-width` > 0: the column
  lines, in `border-color`), `::part(header)` (background-color, transparent for no fill; color: the titles;
  `border-inline-end-width`: the dividers; `border-block-end-width`: the bottom line; `border-color`),
  `::part(header-hover)` and `::part(header-pressed)` (background-color overlays below the title and borders),
  `::part(selection)` (background-color, color: selected text), `::part(selection-inactive)` (background-color:
  the selection while the grid is not focused), `::part(hover)` (background-color), `::part(cursor)` (the active
  row's frame in `.rows` mode: background-color, border widths, border-color, border-radius; one
  `border-inline-start-width` makes a bar at the row's start), `::part(disclosure)` (color: a tree row's arrow). The kit's rules turn row and
  column lines on only for `.cells` grids (class `cells`, added by `ui.grid`). The dark and contrast guards and the
  grid's own classes apply, live. Example: `table.files::part(row) { border-block-end-width: 0 }`,
  `table.files::part(row-alt) { background-color: transparent }`. `border-block-end: none` (and `border`,
  `border-block-start`, `border-inline-start`, `border-inline-end`: `none`, a width, `solid`, a colour for the one
  `border-color`) compile too; `border-bottom` is physical and refused with the logical name (L013). Row height and text size are code: `ui.setRowHeight(grid, to:)`,
  `ui.setGridFont(grid, size:)`. The default row height derives from the font size (decision 015 #5:
  `uiGridRowHeight`, 1.5 × the size rounded, 20 at 13 points), so `setGridFont` alone changes it; a height given to
  `ui.grid(…, by:)` or `setRowHeight` wins. The font family is the sheet's: `table.code { font-family: ui-monospace }`
  sets the cells, titles and group headers (read from the `row` part, which inherits it), and may change live.
- R25 Light and dark themes, focus ring (spec 011 look 3.8), inactive-window selection color as `UiList`.
- R40 **Hover.** Mouse moves are hit-tested against the grid's geometry (header cell, divider, row, cell; no node
  per cell) and set the hovered row (`.rows`), cell (`.cells`) or header column. A divider uses the resize
  cursor instead. A press takes precedence over hover until release or cancellation, including while the dragged
  header follows the pointer. A hover change damages only the old and new hovered rows, cells or header cells
  (R6) and costs ≤ 1 ms of frame work; leaving the grid clears it. No hover change, no damage.
- R54 **Cell decorations (v1, drawn, no nodes).** `ICells.marks` gives a cell an **icon** (a glyph from an icon font
  or a symbol, registered once with `ui.gridIcon`, drawn before the text at the start edge, mirrored in RTL), a
  **bar** (a fill of the given share of the cell's width from its end edge, behind the text, colour
  `::part(cell-bar)`: the size column's usage bar) and up to four **dots** (7 pt circles after the text, colours
  from `ui.gridDotColors`: tags). They go into the band's rects and batched runs like text (plan "Rendering"), are
  inside the cell so R7 holds (text is cut shorter to leave room), and cost no `text` call. AX: the icon and dots
  are not read; the app's `text` stays the cell's value.
  Built so far (2026-12-23): `CellStyle.busy`, the spinner's three dots (4 pt, 4 apart) where an empty text would be,
  else at the end edge with the text cut to leave them room; one step per 250 ms wake, damaging the dots alone, no
  `text` call, no wake while no busy cell is in view or motion is reduced. Not in `.icons` mode.
- R54a **Icon-view names on two lines** (Dalil, Finder's). `ui.setIconLabelLines(grid, to: 2, by: points)` lets a name in
  `.icons` mode take two lines, each `points` wide; one line as wide as the picture is the start. A name wider than its
  line breaks at the last place UAX #14 allows and that fits (spaces at the line's end need no room), else inside the word
  after the last whole grapheme that fits; what the second line cannot hold is cut in the middle, the ending kept
  (`Truncation.middle`'s rule, R7). Each line is centered; a name of one line stands on the first. `points` above the
  picture's width makes the item that wide, its picture centered over the label, and the items per row follow; selection,
  hover, a drop's mark, a sweep, a press and the AX frame take the whole item. The drag zone's "icon and text" are the
  picture and the lines a name fills. `setIconLabelHeight` is the height of both lines, shared evenly. A rename's field
  covers both, its one line on the first.
- R55 **A growing column.** At most one visible column with `grow = true` takes the grid's width left over by the
  others (never below its `minWidth`; the grid scrolls sideways when the others fill it). Resizing the window
  resizes it alone; a user drag of its divider turns `grow` off for that column (Finder's name column). Each step
  is geometry only (R8's 10 ms).
- R56 **Density.** A change of row height (the `block-size` of `::part(row)`, through a sheet or custom-property
  change) or of the cell font keeps the top visible row at the top, is drawn in the next frame (≤ 16.7 ms for the
  style pass plus the window's new cells), and clears only the shaped runs of the old font. The prototypes' range,
  22–38 pt rows and 11–15 pt text, is tested at both ends.
- R57 **Arrows that keep the selection.** `ui.setArrowsSelect(grid, false)` makes ↑↓ (and Home, End, PageUp,
  PageDown) move only the active row; ⇧ still extends from the anchor, and the app toggles the active row in the
  selection (the prototype's `x`) with `setSelection`. Default `true` (Finder and NSTableView). Space, ⌫ and ⌘⌫ are
  never taken by the grid outside an edit, so the app can map them (inspector, up, trash).
- R59 **Tree rows (Dalil's tree view).** `ICells.depth(grid, at: row)` (default 0) and `ICells.treeState(grid, at:
  row)` (`leaf`, the default, `collapsed`, `expanded`) make a row a tree row; the app keeps the flat visible order,
  as with sort (R18), and answers `expand` / `collapse` by inserting or removing the rows under it (`rowsChanged`).
  Once a row asked has a depth or a disclosure the grid draws as a tree for the window's life: in the first visible
  column every row gets `depth × indent` from the start edge, then a disclosure box one indent wide (`GridLook.indent`,
  16 pt as NSOutlineView), a chevron in it unless a leaf (as NSOutlineView's: a 1.5 pt stroke with round ends, 4.75 by 8 pt, the
  outline text folds and submenus use: › collapsed, ⌄ expanded, ‹ in RTL; grey,
  `::part(disclosure)`'s `color`, the secondary text's, so it follows dark and high contrast and an app's sheet can set it; the selection's text colour on a selected row), and the cell text after it, cut with the ellipsis to the room left (R7). In `.rows`
  mode → on a collapsed row posts `expand` (x row, y 0), on an expanded one moves to its first child; ← on an
  expanded row posts `collapse`, on a collapsed row or a leaf moves to its parent; ⌥→ and ⌥← post `expand` and
  `collapse` with y 1 (all below); RTL swaps the arrows (decision 012, the Mac convention). The keys are read on the
  next frame, through the frame's `ICells` (a walk up to the parent, only on the key). A click on the chevron posts
  `expand` or `collapse` (⌥ for all below) and leaves the selection. AX: `ui.gridRowPlace` gives a row's depth as
  AXDisclosureLevel and `ui.gridRowExpanded` its AXDisclosing, from the window cache (the AXRow records of T23b
  publish them). A flat grid asks the two hooks only for the first visible column's entered cells and keeps its
  paint, its ← → (scroll) and its frame budget. `ui.setDisclosureIcons(grid, to: DisclosureIcons { collapsed, expanded,
  points })` draws the app's own `IconPath`s in the chevron's place and color, fitted in a square `points` wide (16) no
  larger than the box or the row, flipped in RTL when they mirror; `null` brings the chevron back (Dalil's ask).

### Text, RTL and bidi
- R26 **Bidi cell text.** Each cell is one bidi paragraph (kit `text/bidi`), base direction from its first strong
  character, falling back to the grid's direction; Arabic is shaped and joined; mixed Arabic, digits and Latin
  (`notes_ar`) is in visual order. Alignment `.column` means start for `.text`, end for `.number`, in the grid's
  direction, not each string's (NSTableView's `.natural` fault, research §RTL).
- R27 **Group rows.** A row with `rowKind == .group` draws its `text(row, 0)` across all columns in `::part(group)`,
  at the uniform row height, and is skipped by cell navigation and copy (Dalil's group by kind or size).
  With `GridOrder`, group rows come from the order itself: when the app asks for headers, R49's pass puts one view
  row before each non-empty group (`GridOrderView.rowKind` answers `.group` there, R49, and the app's
  `ICells.rowKind` forwards it) and counts the group's rows for the header text (the prototype's "KIND (12)"); a sort moves rows within groups only (R47).
- R28 **Long text.** A cell's text is shaped in pieces of at most `shapeChunk` bytes (CoreText's 10k-unit limit,
  lessons 2026-12-18); one cell never costs more than one screen's budget.
- R29 **Fonts.** Fallback fonts per cell as Lawh labels do (Arabic, CJK, emoji).
- R30 **RTL mirroring.** With the grid in RTL (`dir` or the locale): every column's x is mirrored (`x' = W − x − w`),
  the first column is at the right, frozen columns on the right, the vertical scroll bar on the left, header titles
  start at the right, number cells on the left edge, ← moves to the next column and → to the previous, and the grid
  opens scrolled to its first column (NSTableView's open-at-last-column fault). A mirrored grid's pixels equal the
  LTR grid's mirrored, glyph runs aside (L036, extends L007). Drags mirror too: a column's resize divider is on its
  left edge, dragging it left widens the column; a reorder drag to the left moves the column later in the display
  order; the frozen boundary is on the right.

### Accessibility
- R31 **AXTable.** The grid is an `AXTable` (Role `.table`; not `AXGrid`, which macOS uses for collection views)
  with AXRowCount and AXColumnCount from the counts, AXColumns, AXColumnHeaderUIElements, AXVisibleRows,
  AXSelectedRows (`.rows`) or AXSelectedCells (`.cells`), and AXHeader.
- R32 **Visible window only.** AXRows are the rows in the window (plus frozen) and the 4 overscan rows each side,
  each an `AXRow` with AXIndex and `AXCell` children with AXRowIndexRange, AXColumnIndexRange and value
  `text(row, col)`; they are made on demand from the window, not kept per row, and keep their AX key while their row
  stays in the window (L039). AXRowCount is the full N, not the window's size.
- R33 **VoiceOver past the window.** As NSTableView does, moving is focus-driven: the grid's active cell is the AX
  focus, and an arrow key (with or without VO) moves it, scrolls the grid (R13) and so moves the window; the new row's
  element exists before AXFocusedUIElementChanged is posted. When VoiceOver itself moves to an overscan row, or sends
  AXScrollToVisible or sets AXFocused or AXSelected(Rows/Cells) on an element, the grid makes that row or cell
  active (or selected) and scrolls to it. VoiceOver reaches row N−1 of a 1M-row grid by VO-↓ alone.
- R42 VoiceOver reads the table's size, the column header and the cell value on each move, and the edited value after
  a commit. AXSelectedRowsChanged, AXSelectedCellsChanged, AXFocusedUIElementChanged and AXRowCountChanged are posted
  on change. Checked by a person (hands-on) as well as by the AX dump.
- R43 **Publisher.** The macOS publisher carries what R31–R33 need and lacks today (`src/kit/platform/ax.byn`
  `PlatformAxNode`; `src/kit/ui/access/access.byn:27-35` sets only role, name, value, frame, place, expand,
  choice, labelled-by): AXColumnCount, AXColumns, AXColumnHeaderUIElements, AXVisibleRows, AXSelectedRows,
  AXSelectedCells, AXHeader, AXRowIndexRange and AXColumnIndexRange, the notes of R42, and a way back from an
  element to the app: AXScrollToVisible and setting AXFocused or AXSelected become platform events the grid handles
  (today no AX action reaches the app; `AxNote` is value, focus, layout, selection only).

### Budgets (acceptance numbers, research "Budgets for Lawh's grid")
- R34 **Scroll.** 0 dropped frames on the scripted fling (24 000 pt/s, ×0.95 a frame, 2.5 s) and the scrollbar
  drag (top to bottom in 2 s) at 1M and 10M rows × 30, LTR and RTL; p99 frame ≤ 16.7 ms at 60 Hz.
- R35 **Frame work.** ≤ 8 ms of UI-thread work for a frame where every visible cell is new (the drag), p99; ≤ 8.3 ms
  at 120 Hz when a ProMotion host is available.
- R36 **Operations.** First paint at 1M ≤ 350 ms from process start (warm); first rows of a streamed load and the
  full load as R50; sort as R44 (cached ≤ 16.7 ms; fresh: first screen ≤ 16.7 ms for numbers and ≤ 33 ms for text, full order ≤ 100 ms in the background); filter as R19; filter clear ≤ 20 ms; edit commit, column resize step and column move step to drawn frame ≤ 10 ms.
- R37 **Memory.** Two numbers, both above a dataset-only run of the same app:
  - `grid_mem_mb`, the grid itself (window cache, run cache, band chunks, AX records, selection, style probes):
    ≤ 16 MB, the same at 1M and 10M rows (bitset selection aside: n / 8 bytes);
  - `order_mem_mb`, `GridOrder`'s three reused `i32` buffers: 12 bytes a row, 12 MB at 1M and 120 MB at 10M, and no
    more after any number of sorts, filters and remaps (R19); plus `tieRank` (4 bytes a row) and the
    work lane (8 bytes a row) of R46, so 24 bytes a row in all (24 MB at 1M, 240 MB at 10M); plus the column cache
    (R46), 4.125 bytes a row per cached column and 8.125 with its `desc`, in a slab pool made once
    and capped by `orderCacheMb` (default 64 MB; 15 slabs at 1M, 1 at 10M), never above it and never re-made except
    by capacity doubling while rows stream (bounded abandoned memory, R46).
  The app's key chunks (R45: 8 bytes a row per number column; for names the ICU key, the `0x01` byte and the NFC
  name, about 2.5–3× the name, plus 12 bytes of prefix and offset: ≈ 63–73 MB at 1M names of 20 bytes, ≈ 0.7 GB
  at 10M) are the app's data, not the grid's.
  At 1M the grid itself stays ≤ 16 MB and `GridOrder` ≤ 24 MB fixed plus `orderCacheMb`; the research's 32 MB
  budget (grid overhead with one index array) is kept for the grid plus one order (16 + 4 + 12 MB of R19's
  buffers); the column cache and `tieRank` are what instant sort costs, counted apart. Both are flat over a 10-minute fling loop (no growth per
  frame once Bayān frees strings, 0.5.7). An app keeping its own order arrays (Dalil's `List<i64>`) counts them as its
  data.
- R38 **Idle.** A still grid does nothing per frame (L003, L008, L011 hold) and uses no CPU between events.

- R60 **Drag and drop** (Dalil ask #3). Off until `ui.setGridDrags(grid, to: true)`.
  - `ui.setGridDragDistance(grid, to: points)` changes the 3-point threshold for dragging rows out and reordering
    columns on that grid. A negative or non-finite value restores 3 points. A header divider resize and a selection sweep are unchanged.
  - *Source* (`.rows` mode): a plain press on a row and a move that reaches the threshold posts `dragStart` (x the
    pressed view row, y the selected count); the app answers `ui.beginDrag(paths, as: payload, for: ops, to: ref p)`.
    A press on an unselected row selects it alone first; on a selected row the selection is kept, and a release with no
    drag selects that row alone (Finder). Only a press in the *drag zone* arms it, `ui.setGridDragZone(grid, to:)`:
    `.anywhere`, `.selected` (a selected row), or `.selectedOrName(column)` (also the model column's painted icon and
    text, not the whole cell, on any row; the default, column 0). A plain press outside the zone, below the last row or
    past the columns *sweeps* (Finder): a plain press clears the selection (⌘ and ⇧ keep it), the rows the pointer
    crosses from the press are selected, the past-edge autoscroll steps it, and a marquee (the selection colour at a
    quarter opacity, a 1-point border) shows until the release; RTL mirrors the name's extent. A press below the rows
    sweeps with drags off too. ⇧/⌘ presses on rows extend or toggle (R12); with drags on, one in the zone (judged
    before the press changes the selection) then drags the selection, one outside it sweeps, adding the rows it
    crosses; a ⌘-press on a selected row toggles it off at the release unless it drags. Grids with drags off keep
    R12's range drag. `.decideByDirection(column)` is `.selectedOrName` plus the rest of that column: there the first
    move decides, mostly sideways drags, mostly vertical sweeps (Dalil's rule). `.name(column)`: only the painted icon
    and text of the model column, whether or not the row is selected; elsewhere, a selected row included, sweeps.
    The window losing focus ends an armed press or a sweep: nothing more is selected, and later moves do nothing.
  - *Geometry* (Dalil): `ui.gridInset(grid)` (10 points in `.rows` mode, 0 in `.cells`), `ui.cellAt(grid, at: x,
    by: y) -> GridHit?` (view row, model column; null off the cells), `ui.cellTextRect(grid, at: row, for: col) ->
    PlatformRect?` (the painted text's x and width after any ellipsis, the cell's y and height; window points).
    `ui.anyOverlayOpen()` says whether any overlay is open.
  - *Double click*: a second press counts as one only on the same row and within 4 points of the first; a press on
    another row is a fresh single click (no `activate`; it arms or sweeps as a first press). `ui.list` likewise.
  - *Target*: a drag over the grid posts `dragOver` (x the view row, -1 off the rows; y and `ops` the offered
    operations; `alt`, `cmd` the modifiers), leaving posts `dragExit`, a drop posts `drop` (x the row, y the accepted
    operation, `text` the paths one per line, `alt`, `cmd`). The app picks the operation and answers each `dragOver`
    with `ui.acceptDrop(grid, at: row, as: op, to: ref p)`. Finder's rule (decision 015 7b) is
    `ui.dropOperation(e, to: dir)`, `dir` the folder the drop would land in: move when every dragged file is on its
    volume (`Files.sameVolume`, kit.platform: `stat`'s `st_dev`), copy with the "+" when one is not, ⌥ forces copy and ⌘
    move (`PlatformDrag.pick`); with no folder known an in-app drag moves and another app's copies. On macOS, before
    the app answers a drag of its own (AppKit's own tracking loop), the content view answers move, or copy with ⌥
    held. `acceptDrop` draws a ring
    round that row (a folder) or, row -1, round the whole body; op 0 refuses and shows none. Over the first or last
    whole row in view the grid reveals the next row each `dragOver`. `ui.draggedFiles()` and `ui.draggedPayload()` give
    the drag's files and in-app payload from its enter. Operations are `PlatformDrag` bits: copy 1, move 2, link 4.
  - *Platform*: `dragEnter`, `dragOver`, `dragExit`, `drop`, `dragEnd` events; `Platform.beginDrag`/`acceptDrag`;
    script steps `drag-enter:XxY[@hex+hex]`, `[alt-|cmd-]drag-over:XxY`, `[alt-|cmd-]drop:XxY`, `drag-exit`,
    `drag-end:<op>`. Headless, an enter with no files carries the drag `beginDrag` started (an in-app drag).
    On macOS both are native: the drag out, and drops on the window through the content view's drag callbacks
    (doc 001, "Drag and drop").
    `ui.list` does not drag out yet.
  - Lists (2026-12-21, Dalil): `ui.setListDrops(list, to: true)` takes drops on a `ui.list`'s rows with the same events, `x` the list row; `acceptDrop` gives the row (or the whole list, -1) the `drop-target` class the look rings. Lists do not drag out yet.

## Laws (proposed, for `docs/laws/`)
Created as `status: proposed`; the owner enacts them. Numbers follow L033.

| Id | Title | Statement (short) | Proof sketch |
|---|---|---|---|
| L034 | Grid work is bounded by the visible cells | For any row count n and scroll script, nodes, `text` calls, runs recorded and AX elements per frame are ≤ visible cells + a constant, equal for n = 1k and n = 1M (extends L025) | counting `ICells` fake, UiTest |
| L035 | A scrolled grid equals a fresh grid | After any script, the grid's frame equals a grid built fresh at the same offset, selection and columns (L001 for the grid's caches) | snapshot compare, random scripts |
| L036 | An RTL grid mirrors the LTR grid | Same data and state, `dir=rtl`: every cell rect, divider and selection rect is the LTR one mirrored about the grid's center | rect dump compare |
| L037 | Copy then paste is identity | For every matrix of strings, `GridTsv.parse(GridTsv.encode(m)) == m` | property test, generated cells with tabs, LFs, quotes, Arabic |
| L038 | The selection stays in range | After any event sequence and data change, the active cell and every range lie inside the counts, ranges are normalized (sorted, none overlapping or adjacent), removed rows are not selected, and ranges plus bitset select the same rows as a reference set | fuzz (spec 014 `UiFuzz`) |
| L039 | The AX table matches the window | AXRowCount = rowCount, AX rows = window rows in order, each AXCell value = `text(row, col)`, keys stable while a row stays in view | AX dump vs fake |
| L040 | A still grid asks nothing | A frame with no input and no change calls `text` zero times and shapes nothing | counting fake |
| L041 | GridOrder is a stable permutation | `sort` and `filter` return each kept index once, filter keeps exactly the matches, sort is ordered and stable | property test vs a reference sort |
| L042 | Cancelling an edit changes nothing | Esc after any typing leaves the data, selection and scroll as before the edit and focus on the cell | UiTest |
| L043 | Declared damage covers the change | When a node gives damage rects instead of its extent (plan "Damage"), a frame drawn only inside the frame's damage equals the same frame drawn whole | `LAWH_DAMAGE_CHECK` logic headless, random grid scripts with hover, selection, edits, appends |
| L054 | Sort keys agree with the collator (rev. 2) | For all strings a, b: the sign of the byte comparison of their text keys equals `ucol_strcoll` under the same attributes (locale, numeric, secondary strength) when that is non-zero, and else the order of their NFC bytes; equal keys mean equal NFC strings | property test: generated names with digit runs in several scripts, leading zeros, case, accents NFC and NFD, Arabic hamza forms, emoji |
| L055 | The kept order is a fresh sort (rev. 2) | After any sequence of appends, key changes, reversals, group and filter changes and arranges, `GridOrder`'s view equals a fresh stable sort of the current keys by (group, key, tie key ascending, row id), filtered | property test vs a reference sort (and Dalil's `arranged()` on ASCII names) |
| L056 | A reorder keeps identity (rev. 2) | After any reorder (sort, reversal, filter, streamed merge, key change), the selection, anchor, active row, editor and top visible row name the same model rows as before, less rows the filter removed, and the editor's text and caret are unchanged | fuzz: streamed shuffled batches with clicks, ⇧-clicks and edits interleaved, against a reference set of model ids |

## Parity (AGENTS.md Rules)
Per metric, the bar is the best measured rival, not the average.

| Rival | Role | Fair settings (recorded with the numbers) |
|---|---|---|
| CoreText prototype (`~/Developer/extrode.com/research/grids`) | The speed bar: our own design in Swift, the fastest native result | release `-O`, as in research 015 |
| **NSTableView, view-based**, AppKit twin `native-twins/macos/appkit-grid/` | Behavior, AX and look bar on macOS; second speed reference | `-O`; cell reuse (`makeView(withIdentifier:)`), fixed `rowHeight`, `usesAutomaticRowHeights` off, `.plain` style, layer-backed, `reloadData(forRowIndexes:columnIndexes:)` for edits; the frame-based NSTextField variant run beside it and the better taken per metric |
| **Glide Data Grid 6** (web) | The web bar: matches the prototype on scroll at 14 MB heap | production build, cells computed on demand, no row objects (research's `web-bench.mjs`) |
| egui `TableBuilder` | Frame-work reference (scroll only) | release; unpaced frames noted |
| **Flat** (`~/Developer/extrode.com/flat`, Avalonia + DuckDB, rev. 2) | The in-house bar for load and sort (R44, R50), doc 020 | Release build (NativeAOT as it ships), its 255 MB sample, parse cache cleared for cold and present for warm (its warm fast path), the DuckDB memory limit at its default, same machine and window size; sort and load timed to its drawn frame |
| **Finder** (rev. 2) | Behavior bar for sort, inline rename and Tab-to-next, and the batch-rename sheet; name order through `localizedStandardCompare:` (R45: differences recorded, not claimed equal) | List view, "Use groups" off and on, a local APFS folder; hands-on, plus T8a's corpus order compared by a Swift tool |
| GTK 4 `GtkColumnView` (later, phase 3) | Linux bar | `GtkSingleSelection` over a `GListModel` with no per-row GObject beyond the window, fixed row height |
| Qt 6 `QTableView` (later, phase 3) | Linux second | `QAbstractTableModel`, vertical header in `QHeaderView::Fixed` mode with a set default section size, no `QSortFilterProxyModel` on the hot path |
| Win32 ListView, `LVS_REPORT` with `LVS_OWNERDATA` (later, phase 4) | Windows bar | virtual mode, `LVN_GETDISPINFO`, double buffering on |

The AppKit twin reads the same dataset (`Data.swift`'s `cell(r, c)`) and takes the twin flags of spec 016 R3, plus
`--rows N`, `--rtl`, `--bench fling|drag|sort|filter|edit|resize|move`.

Pass rules (set after two weeks of numbers, as 016 R7): budgets R34–R38 absolute; time and memory ≤ 1.10 × the best
rival per metric; behavior end states equal NSTableView's per script; AX: no role or attribute NSTableView exposes
that the grid lacks (R31–R33, R43).

## Benchmarks (`benchmarks/`, suite `grid`)
Rows as `benchmarks/README.md`: `case` is the size (`rows-1m`, `rows-10m`, `rows-100k`), `app` one of `lawh-grid`,
`coretext-prototype`, `nstableview-view`, `nstableview-frame`, `glide`, `egui`, `flat` (rev. 2), later `gtk-columnview`,
`qt-tableview`, `win32-listview`. Metrics already in the ledger keep their names.

| Metric | Script | Unit |
|---|---|---|
| `first_paint_ms` | process start to first drawn frame, warm | ms |
| `fling_p50_ms`, `fling_p99_ms`, `fling_dropped_frames` | research fling, 150 vsyncs | ms, frames |
| `drag_p50_ms`, `drag_p99_ms`, `drag_dropped_frames`, `drag_reach` | scrollbar drag, 120 vsyncs | ms, frames, 0/1 |
| `drag_work_p99_ms` (new) | UI-thread work per drag frame (R35) | ms |
| `fling_rtl_dropped_frames`, `drag_rtl_dropped_frames` (new) | the same with `--rtl` | frames |
| `keyrepeat_dropped_frames` (new) | ↓ held for 5 s at 30 Hz, `.rows` mode | frames |
| `sort_ms`, `filter_ms`, `filter_clear_ms` (new) | `amount` desc; `city_ar == "القاهرة"`; clear, each to drawn frame | ms |
| `sort_ui_max_ms` (new) | longest UI-thread handler while the sort runs | ms |
| `edit_ms`, `resize_ms`, `move_ms` | commit / one step to drawn frame | ms |
| `copy_100k_ms` (new) | ⌘C of 100k rows × 5 cols to clipboard | ms |
| `peak_mem_mb`, `grid_mem_mb`, `order_mem_mb` (new) | peak footprint; grid and `GridOrder` footprint above a dataset-only run (R37) | MB |
| `remap_ms` (new) | `GridOrder.remap` of ⌘A then a 50% filter, and of half the rows then an unrelated sort | ms |
| `hover_work_ms` (new) | frame work for a pointer move across rows (R40) | ms |
| `append_dropped_frames` (new) | 1,000 rows a second appended to 1M for 10 s, pinned by the app (R41) | frames |
| `idle_cpu_pct` (new) | 10 s still window | % |
| `sort_cached_ms`, `sort_reverse_ms`, `sort_fresh_ms` (rev. 2) | click to drawn frame: a cached key, the shown key reversed, a key never sorted; per key `name`, `modified`, `size`, `kind` of the file fixture and `amount` of the research one (R44) | ms |
| `first_screen_ms` (decision 009, pending re-review) | click to the drawn first screen of a fresh key, visible-first path; per key type, at the top and scrolled deep with a selection, 1M and 10M (R44) | ms |
| `perm_build_ms` (rev. 2) | one column's permutation on the pool, per key type (R46) | ms |
| `first_rows_ms`, `full_load_ms`, `sort_after_load_ms` (rev. 2) | Flat's 255 MB sample, cold and warm, against `app: flat` (R50) | ms |
| `stream_dropped_frames` (rev. 2) | frames dropped while 1M rows stream in, the user flinging (R50) | frames |
| `rename_commit_ms` (rev. 2) | inline rename commit to the drawn re-sorted frame, sorted by name, 1M rows (R51) | ms |
| `rename_preview_ms`, `rename_check_ms`, `rename_apply_ms` (rev. 2) | a keystroke in the find field to the drawn preview column over 1M selected rows; the conflict check; apply of 10k to the re-sorted frame (R53) | ms |
| `reorder_ms`, `reorder_dropped_frames` (rev. 2) | a streamed merge or key change to the drawn reorder at 1M, the user scrolling and clicking (R58) | ms, frames |
| `density_ms` (rev. 2) | row height 22 → 38 pt to the drawn frame (R56) | ms |

Micro-benchmarks for the record and present paths (plan "Glyph runs"), headless, suite `perf`: `grid_record_us`
(`Renderer.render` of one body band, 1,500 cells, after a scroll) and `grid_present_us` (`drawChunk` of that band
with a counting platform), before and after batching and the contained fast path.

Each run appends its rows and writes `benchmarks/reports/YYYY-MM-DD-grid-<n>.md` with rival versions and settings.

## Hands-on
Every comparison run ends with a person at the machine (AGENTS.md "Numbers inform, people decide"), notes in the
report:
1. Fling and drag a 1M-row grid with the trackpad and the scroll bar, LTR and Arabic, beside the AppKit twin and
   Glide in Chrome: blank or torn rows, stutter, text popping in.
2. Resize and reorder columns by hand, LTR and RTL; double-click a divider; drag a column over the frozen edge.
3. Select with click, ⇧, ⌘, ⌘A, arrows held down; right-click an unselected row; hover across rows; copy into
   Numbers and TextEdit; paste a range back.
4. Rename in Dalil: Return, type Arabic with the system IME, scroll away and back, Esc, Return.
5. VoiceOver on: move by cell, read headers, hear the row count, VO-↓ past the window's last row; compare to the
   twin.
6. Dark mode, the inactive window, a custom sheet.
7. (rev. 2) Sort a 1M-entry list by every column, back and forth, quickly, beside Flat on its sample and Finder on a
   large folder: any visible wait, flash or jump; does the selected row stay in view; folders stay first.
8. (rev. 2) Open the 1M listing cold and warm beside Flat: when do rows appear, do they jump while it fills.
9. (rev. 2) Rename in place with Return and F2, then Tab through ten names; a batch rename of 1,000 files with a
   counter, a conflict, a hand edit in the preview column, Apply, undo. Compare to Finder's rename and its "Rename
   N items" sheet.
10. (rev. 2) Density from 22 to 38 pt and back while scrolled deep: the top row stays.
11. (rev. 2) Names in French, Arabic (hamza forms, Arabic-Indic digits) and with numbers, sorted beside Finder: any
    order a person would call wrong. Select and rename files while a 1M listing streams in: nothing jumps to the
    wrong file.
12. (decision 009, pending re-review) A fresh sort by name of the 10M listing, at the top and scrolled deep with a
    selection: the first screen right at once, the selected row where it was; scroll into the placeholders and
    back; Page Down, type-select and a ⇧-click during the build; nothing jumps when the order lands. VoiceOver hears
    "Sorted by Name". Beside Finder on its largest folder.

## Open questions
- Bayān 0.5.6 leaks every string made per event (lessons 2026-12-18): `text` returns one per new cell. R37's "flat"
  holds only from Bayān 0.5.7 (Lawh 0.2.0's pin); until then the window cache keeps calls to new cells only.
- AX actions back to the app (R43): an `NSAccessibilityElement` subclass with `@exportC` IMPs that record the
  request and post an idle mark, as the close delegate does (`src/kit/platform/macos/close.byn:66-87`). Confirm the
  route in T23a before T23b.
- Whether L019 (AX tree matches nodes) is amended for the grid's virtual AX elements, or the grid's elements get
  their own law (L039). Proposed: amend L019's scope to "nodes and grid elements".
- (rev. 2) The R44–R49 and R58 numbers are estimates from memory-bandwidth arithmetic (an O(n) pass over 4 MB of `i32`, radix
  passes skipped by histogram), not measurements: T8b records them headless first; if a fused pass misses 6 ms at
  1M in Bayān, the fallback is to draw the window's rows first (the pass emits the top rows, the frame draws, the
  pass finishes on the pool).
- (rev. 2) ICU from `libicucore` is not in the macOS SDK (R45, Risk): the owner accepts own FFI declarations, or
  takes the CFString-rank fallback.
- (rev. 2) Bayān std asks for R53 (Dalil, through T27a): `renameatx_np` with `RENAME_EXCL` (and `RENAME_SWAP`), NFC
  normalization and full case folding, the volume's case sensitivity. Until they land Dalil can't ship batch
  rename safely.
- (third review; answered) A fresh text sort where all but a few names share ~24 key bytes past the column's common
  prefix is estimated at ≈ 180 ms at 1M and ≈ 2.1 s at 10M (R46 "Build"). The owner accepts it ("how often does a
  user have 1M files in one folder?") with visible-first sorting (decision 009): it now delays only the background
  finish. T8b measures it.
- (decision 009, pending re-review) A rank-range window job (select the ranks under a deep scroll during a full
  build) if hands-on 12 shows placeholders for too long at 10M.
- (rev. 2) Whether the compute pool runs jobs on more than one worker on Bayān 0.5.6 decides whether columns build
  in parallel (R46); the budgets assume one worker.
- (rev. 2) Tie semantics: R47 keeps Dalil's current rule (ties A→Z under either direction). If the owner prefers a
  pure reversal (ties Z→A when descending, as some explorers do), reversal becomes free for every key.
- (rev. 2) A 1M-entry listing is the grid's budget; reading 1M directory entries fast is Dalil's (three calls per
  name today, `entry.byn:44-57`; it needs bulk metadata from Bayān std). R50's Flat comparison uses a CSV so both
  apps do the same work.
- (rev. 2) Group rows (R27, T28) sit in phase 6, after the Dalil handoff (T27), though the prototypes group by
  default in some views; the owner may move T28 earlier.
