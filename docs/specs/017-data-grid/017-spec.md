# 017 — Data grid
Status: draft (2026-12-18); nothing built. Revised 2026-12-18 for instant sort, streaming load and rename
(R44–R57; study `docs/architecture/020-flat-and-file-pilot.md`).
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
public struct CellMarks {
    i32 icon = -1          // a glyph id from ui.gridIcon(grid, font:, glyph:), drawn before the text (R54)
    f64 bar = -1.0         // 0..1: a fill behind the cell from the end edge, as wide as that share (R54)
    u32 dots = 0           // up to 4 colour slots, 8 bits each: indices into ui.gridDotColors (R54)
}
```

The order helper, `kit.ui.control.GridOrder` (R19, revised by R44–R49; headless, the app calls it):
```
var o = GridOrder(rows: n)                                  // buffers sized to n, grown never shrunk
o.setKey(col: 0, text: keys)        // keys: GridTextKeys (sort-key bytes + u64 prefix per row, R45)
o.setKey(col: 1, i64: sizes)        // or f64:, or code: (u16, the app's rank of each code)
o.setGroup(codes)                   // u8 per row: folders first, or a group-by bucket (R47); null for none
o.setTie(col: 0)                    // the stable secondary key, ascending under either direction (R47)
o.arrange(by: 1, descending: true, keep: filterBits)   // -> a ticket; the result lands as a GridOrder event
o.modelAt(viewRow) -> i64           // O(1); what ICells.text uses to find the row
o.append(from: n, by: k)            // rows streamed in (R48); keys for them already set
o.changed(rows: ids)                // keys of k rows changed: a rename (R48)
o.remap(selection) -> GridSelection // R20, fused into arrange when passed to it (R49)
```

Building and changing (on `Ui`, like `list`):
`ui.grid(to:, columns:, rowHeight: = from CSS)`, `ui.setColumns`, `ui.setFrozen(grid, rows:, columns:)`,
`ui.cellsChanged(grid, rows: a..<b, columns: c..<d)`, `ui.rowsChanged(grid, from:, by:)` (insert or remove, as
`UiList`), `ui.gridReset(grid)` (order or filter changed: everything new), `ui.setSelection(grid, to:)`,
`ui.focusCell`, `ui.scrollToCell`, `ui.beginEdit(grid, row:, col:)`, `ui.gridEditor(grid) -> NodeId?` (the overlaid
field, for its existing setters). The frame call is `uiFrame(ref ui, to:, through: ref cells)` as for lists.
Revision 2 adds `ui.rowLook(grid, name) -> i32`, `ui.gridIcon`, `ui.gridDotColors` (R52, R54),
`ui.setArrowsSelect(grid, on)` (R57), and `ui.setEditColumn(grid, col)` and `ui.setEditInvalid(grid, on)` (R51).

What the user did comes back as `control` events (spec 011 R7a), `source` the grid: `select`, `activate` (x row,
y col), `sort` (x model column), `columnResize`, `columnMove`, `editBegin`, `editCommit` (text, x, y), `editCancel`,
`paste` (text, x, y: the anchor), `find` (text: the type-select prefix), `copyTooLarge`, `contextMenu` (x row,
y col; −1 for the header or empty space; the pointer's window point is the event's last pointer position),
`editNext` (text, x row, y col: Tab or ⇧Tab during an edit, R51).

## Requirements
R39–R43 were added in review and R44–R57 in revision 2 (both 2026-12-18); each sits under its topic, so numbers are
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
  partly shown edge cells. Single line only: a line break in cell text shows as a space.
- R41 **Streaming appends.** `rowsChanged(grid, from: rowCount, by: k)` appends `k` rows: the scroll offset, the
  selection and the window's cached cells stay; only the scroll range and the rows that entered the window change.
  Appending 1,000 rows a second to a 1M-row grid drops no frame. Keeping the view pinned to the bottom is the app's
  job (`scrollToCell` after the append when it was at the end); the grid does not follow by itself.

### Columns
- R8 **Resize.** Dragging a header divider resizes the column live, not below `minWidth`; each step is drawn within
  10 ms. Double-clicking the divider fits the column to the widest of the header and the cells in the window.
  `columnResize` is posted at drag end.
- R9 **Reorder.** Dragging a header moves the column; the others make room; drop posts `columnMove`. A column cannot
  be dragged across the frozen boundary. Each step drawn within 10 ms. `col` in `ICells` stays the model column.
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
  except while editing. Moving reveals the active cell with the least scroll. Held arrows repeat at the system rate
  with every repeat drawn (no dropped frame).
- R14 **Bounds.** After any input and any `rowsChanged`, `gridReset` or column change, the active cell and every range
  are inside the counts, and removed rows leave the selection (L038).
- R15 **Type select.** In `.rows` mode, printable keys within 1 s of each other post `find` with the prefix so far;
  the app answers with `focusCell`. The grid does not search the data.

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
    equality ≤ 20 ms (≤ 50 ms at 10M). **Tightened by R44** for sorts: a cached key in the next frame, a fresh key
    ≤ 100 ms at 1M and ≤ 1 s at 10M. The UI thread stays responsive meanwhile (spec 013: no handler over 12 ms) and
    a superseded sort's result is dropped (L032).
- R20 **Selection across a reorder.** `gridReset` keeps the selection by view index unless the app restores it:
  `GridOrder.remap(selection, from: old, to: new)` maps it through the two index arrays in O(n) on the compute pool
  (the inverse of `new` built in the scratch buffer); rows the filter removed leave it. Dalil's "selection survives
  a sort" uses it. **Fragmentation guard:** remap builds its result as a row bitset and converts it to normalized
  ranges (R12), keeping the bitset when that would pass `gridRangeMax`. So ⌘A on 1M rows then a 50% filter is one
  range, and the first half selected then a sort by an unrelated key is one 125 KB bitset, not 250k ranges; either
  remap takes ≤ 50 ms at 1M. A remap after a *sort* is fused into the sort's pass and costs no separate time (R49).

### Instant sort and streaming load (revision 2; doc 020)
- R44 **Instant sort, and who owns what.** On the reference host, at 1M rows, from the header click to the drawn
  frame with the new order:
  - a **cached** key (its permutation is in the cache, R46), either direction: ≤ 16.7 ms, i.e. the next frame,
    selection kept (R49) and no frame dropped;
  - **reversing** the current key: the same ≤ 16.7 ms;
  - a **fresh** key (no permutation yet): ≤ 100 ms, the UI handling every event meanwhile (spec 013: no handler
    over 12 ms) and the old order drawn until the new one lands;
  - at 10M: cached ≤ 100 ms, fresh ≤ 1 s.
  Flat copies the whole table per sort (`CREATE TABLE … ORDER BY`, doc 020 §1); none of this copies a value.
  **Ownership.** The `table` control still only draws view rows (R18). **Dalil** (the app) owns its rows, their
  columnar keys (it fills them as rows are read, with the kit's key builders), its `Arrangement` and the mapping from
  it to `GridOrder` calls (key, direction, folders first or group-by as the group code, the filter as a bitset), its
  rename planner, and its old `arranged()` as the test oracle. **`GridOrder`** (kit) owns the permutations: the
  key builders (R45), the cache (R46), groups and ties (R47), upkeep on append and key change (R48), the view pass
  with filter and selection (R49), the buffers, and the compute-pool jobs. It never holds or copies a value: only
  `i32` positions, bitsets and the keys the app handed it.
- R45 **Typed columnar keys, collation done once.** A key column is one of `i64` (sizes, times), `f64` (mapped to
  an order-preserving `u64`), `code` (`u16` per row with the app's rank per code: kind), or **text**. A text key is
  built once per row when the row arrives, by `GridTextKeys.add(s, natural:, caseless:)`: a byte string whose plain
  byte order is the app's comparison (natural digit runs, caseless, then the raw bytes so the order is total),
  stored in one byte arena with offsets, plus its first 8 bytes as a `u64` prefix column. No string is compared
  during a sort. Cost ≤ 0.5 µs a key (≤ 500 ms of compute-pool time for 1M names, spread over the load). The keys
  agree with Dalil's `naturalCompare` exactly (L044); memory is the app's (R37).
- R46 **A permutation cache.** For each key column used, `GridOrder` keeps its full ascending permutation (`i32`
  per row, ties in tie-key order, grouped by R47's code) and a **tie-run bitset** (1 bit per row: "this row starts a
  new key value"). Built:
  - **numbers and codes:** stable LSD radix sort over the tie key's order, 8 bits a pass, **skipping every pass
    whose histogram has one bucket** (sizes below 2^40 take 5 passes, a folder's times 5–6, a code 1–2);
  - **text:** LSD radix on the `u64` prefix, then each run of equal prefixes (rare, short) ordered by comparing the
    rest of the key bytes;
  - on the compute pool, one job per column; columns build in parallel when the pool has more than one worker.
  **Reversing** never sorts: with no ties in a group (names in one folder), the view walks the permutation backward
  within each group (`modelAt` is O(1), zero work, zero memory); with ties, one sequential O(n) pass emits the
  tie runs in reverse order, each run kept forward (no key is read; ≤ 4 ms at 1M), and the result is cached as that
  column's descending permutation. The cache holds the shown order and, by least recent use, as many columns as
  fit `orderCacheMb` (default 64 MB: every Dalil column at 1M, one or two at 10M). After a listing completes, the
  name, modified and size columns are built in the background in that order, so the first click on them is
  already cached.
- R47 **Groups and a stable secondary key.** The order is (group code, key, tie key). The group code is the app's
  (`u8` per row: folders before files under "folders first", or the group-by bucket, R27), kept in its order under
  either direction, as Dalil's `comesBefore` does (`entry.byn:22-32`). The tie key (Dalil: the name; for rows from
  several folders, the path) stays **ascending under either direction**, and a final tie by row id makes the order
  total. So reversing a sort by size lists equal sizes A→Z both ways, as Dalil's `arranged()` does today.
- R48 **Incremental upkeep.**
  - **Append** (a streamed batch of k rows, R41): the batch is sorted alone (radix, O(k)) into a pending run per
    cached column; the shown column merges its pending run into its permutation (one O(n + k) pass on the pool) at
    most every 100 ms while rows stream, and at the end; other columns merge when next shown or when the pending
    run passes n/8 rows. Total merge work over a whole load stays O(n log n).
  - **Key change** (a rename, a size change from file watching): the k changed rows are dropped from each affected
    permutation in one compaction pass, sorted alone and merged back: O(n + k log k), ≤ 10 ms for k ≤ 10,000 at
    1M, for the shown column; other columns are marked stale and rebuilt in the background. A tie-key change (a
    rename) re-merges only the runs it touched in the other columns; the run bitset finds them.
  - The maintained order always equals a fresh stable sort of the current keys (L045).
- R49 **One pass per arrange.** `arrange` composes, in one sequential O(n) pass over the chosen permutation, the
  direction (R46), the filter (a membership bitset the app builds once per filter text; the pass only tests bits),
  and the selection remap: the selection is held, before the pass, as a bitset of model rows; the pass writes the
  new view selection and finds the active row's new position. The view keeps the active row where it was on screen
  if it is still in the result, else the top. Cost ≤ 6 ms at 1M (inline on the UI thread up to 1M rows, on the pool
  above), leaving the frame's other ≤ 8 ms (R35) for the window's new cells.
- R50 **Streaming load: rows on screen before the load ends.** A listing arrives as batches through
  `rowsChanged(from: rowCount, by: k)` (R41); the grid draws whatever has arrived, in the current arrangement.
  - **First rows:** the first frame with rows is drawn ≤ 50 ms after the first batch (≥ 1 screen of rows) reaches
    the app.
  - **While streaming** the order is provisional: R48 merges at most every 100 ms; the top visible row stays at its
    screen position (the scroll offset follows it) unless the view is at the top and the user hasn't scrolled, as
    Finder fills a window. Selection, an edit in progress and the scroll bar stay usable throughout. Sorting during
    the stream works: it sorts what has arrived and keeps merging.
  - **Against Flat, on the same file and machine** (doc 020 §1; Flat draws nothing until its import ends): the
    1,004,894 × 28 sample CSV (255 MB), read by the demo's streaming reader (T3a), versus Flat's release build with
    its parse cache cleared (cold) and present (warm):
    - `first_rows_ms` ≤ 150 ms cold and ≤ 50 ms warm: under Flat's whole load, 0.92 s cold
      (`001-plan.md:106`) and 300–400 ms warm (owner);
    - `full_load_ms` (all rows in, shown column merged, the grid idle) below Flat's measured cold and warm load
      (target ≤ 0.8 s cold, ≤ 250 ms warm);
    - `sort_after_load_ms`: the first sort by name, modified or size after `full_load_ms` meets R44's cached bound.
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
  `cellsChanged`, or calls `beginEdit` again to refuse. Cancel changes nothing and returns focus to the cell (L042).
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
  a run of renames needs no mouse. A refused commit keeps the editor open with its text, and
  `ui.setEditInvalid(grid, true)` gives it the `:invalid` look (`::part(editor):invalid`) until the next keystroke.
  Commit to drawn frame ≤ 10 ms (R22) **including** the re-sort of the renamed row when the grid is sorted by name
  (R48): the row moves to its new place and stays selected and revealed.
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
    (dim), `conflict` (error colour) and `cut` and `hidden` (opacity 0.42 and 0.45).
  - **Hand edits** in the preview column are ordinary edits (R21, `editable` true there); the app keeps them as
    overrides.
  - **Only the affected rows**, when the app asks: a filter by the selection's bitset through `GridOrder` (R49),
    undone when the preview closes, with the selection and scroll restored.
- R53 **Batch rename (Dalil, on R51 and R52), acceptance.** ⌘⇧R over the selection (or every file of the folder when at
  most one is selected, as the prototype): find and replace with optional regex, prefix, suffix, a template with
  `{name}` `{n}` `{ext}` `{date}`, counter start and width, case modes, through Dalil's `RenamePlan`. Each keystroke
  in the rename fields is drawn within one frame at any selection size (window cells only); duplicate and
  existing-name checks over the whole selection run on the compute pool, ≤ 100 ms at 1M selected, and their result
  re-asks only the preview column (R52). Apply renames on disk as one undo step (Dalil's op log), then updates the
  name keys and re-sorts by merging the k renamed rows (R48): ≤ 100 ms from the last rename to the drawn re-sorted
  frame at k = 10,000 of 1M.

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
- R25 Light and dark themes, focus ring (spec 011 look 3.8), inactive-window selection color as `UiList`.
- R40 **Hover.** Mouse moves are hit-tested against the grid's geometry (header cell, divider, row, cell; no node
  per cell) and set the hovered row (`.rows`) or cell (`.cells`) and the header's hovered column, for `:hover` rules
  and the resize cursor over a divider. A hover change damages only the old and new hovered row or cell (R6) and
  costs ≤ 1 ms of frame work; leaving the grid clears it. No hover change, no damage.
- R54 **Cell decorations (v1, drawn, no nodes).** `ICells.marks` gives a cell an **icon** (a glyph from an icon font
  or a symbol, registered once with `ui.gridIcon`, drawn before the text at the start edge, mirrored in RTL), a
  **bar** (a fill of the given share of the cell's width from its end edge, behind the text, colour
  `::part(cell-bar)`: the size column's usage bar) and up to four **dots** (7 pt circles after the text, colours
  from `ui.gridDotColors`: tags). They go into the band's rects and batched runs like text (plan "Rendering"), are
  inside the cell so R7 holds (text is cut shorter to leave room), and cost no `text` call. AX: the icon and dots
  are not read; the app's `text` stays the cell's value.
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

### Text, RTL and bidi
- R26 **Bidi cell text.** Each cell is one bidi paragraph (kit `text/bidi`), base direction from its first strong
  character, falling back to the grid's direction; Arabic is shaped and joined; mixed Arabic, digits and Latin
  (`notes_ar`) is in visual order. Alignment `.column` means start for `.text`, end for `.number`, in the grid's
  direction, not each string's (NSTableView's `.natural` fault, research §RTL).
- R27 **Group rows.** A row with `rowKind == .group` draws its `text(row, 0)` across all columns in `::part(group)`,
  at the uniform row height, and is skipped by cell navigation and copy (Dalil's group by kind or size).
  With `GridOrder`, group rows come from the order itself: when the app asks for headers, R49's pass puts one view
  row before each non-empty group (`modelAt` answers `GridOrder.groupRow(g)`, a negative id) and counts the group's
  rows for the header text (the prototype's "KIND (12)"); a sort moves rows within groups only (R47).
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
  full load as R50; sort as R44 (cached ≤ 16.7 ms, fresh ≤ 100 ms); filter as R19; filter clear ≤ 20 ms; edit commit, column resize step and column move step to drawn frame ≤ 10 ms.
- R37 **Memory.** Two numbers, both above a dataset-only run of the same app:
  - `grid_mem_mb`, the grid itself (window cache, run cache, band chunks, AX records, selection, style probes):
    ≤ 16 MB, the same at 1M and 10M rows (bitset selection aside: n / 8 bytes);
  - `order_mem_mb`, `GridOrder`'s three reused `i32` buffers: 12 bytes a row, 12 MB at 1M and 120 MB at 10M, and no
    more after any number of sorts, filters and remaps (R19); plus the permutation cache (R46), 4.125 bytes a row
    per cached direction of a column, capped by `orderCacheMb` (default 64 MB) and never above it.
  The app's key columns (R45: about 8 bytes a row per number column, and for names the key bytes, about 1.2 × the
  name, plus 12 bytes of prefix and offset) are the app's data, not the grid's.
  At 1M the grid and the three buffers together stay ≤ 32 MB (the research budget); the permutation cache is
  counted apart, within `orderCacheMb`. Both are flat over a 10-minute fling loop (no growth per
  frame once Bayān frees strings, 0.5.7). An app keeping its own order arrays (Dalil's `List<i64>`) counts them as its
  data.
- R38 **Idle.** A still grid does nothing per frame (L003, L008, L011 hold) and uses no CPU between events.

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
| L044 | Sort keys agree with the comparison (rev. 2) | For all strings a, b: the sign of the byte comparison of `GridTextKeys` keys equals the app comparison's (Dalil's `naturalCompare`, caseless), and equal keys mean equal strings | property test: generated names with digit runs, leading zeros, case, Arabic, emoji |
| L045 | The kept order is a fresh sort (rev. 2) | After any sequence of appends, key changes, reversals, group and filter changes and arranges, `GridOrder`'s view equals a fresh stable sort of the current keys by (group, key, tie key ascending, row id), filtered, and the selection selects the same model rows as before | property test vs Dalil's `arranged()` and a reference sort |

## Parity (AGENTS.md Rules)
Per metric, the bar is the best measured rival, not the average.

| Rival | Role | Fair settings (recorded with the numbers) |
|---|---|---|
| CoreText prototype (`~/Developer/research/grids`) | The speed bar: our own design in Swift, the fastest native result | release `-O`, as in research 015 |
| **NSTableView, view-based**, AppKit twin `native-twins/macos/appkit-grid/` | Behavior, AX and look bar on macOS; second speed reference | `-O`; cell reuse (`makeView(withIdentifier:)`), fixed `rowHeight`, `usesAutomaticRowHeights` off, `.plain` style, layer-backed, `reloadData(forRowIndexes:columnIndexes:)` for edits; the frame-based NSTextField variant run beside it and the better taken per metric |
| **Glide Data Grid 6** (web) | The web bar: matches the prototype on scroll at 14 MB heap | production build, cells computed on demand, no row objects (research's `web-bench.mjs`) |
| egui `TableBuilder` | Frame-work reference (scroll only) | release; unpaced frames noted |
| **Flat** (`~/Developer/extrode.com/flat`, Avalonia + DuckDB, rev. 2) | The in-house bar for load and sort (R44, R50), doc 020 | Release build (NativeAOT as it ships), its 255 MB sample, parse cache cleared for cold and present for warm (its warm fast path), the DuckDB memory limit at its default, same machine and window size; sort and load timed to its drawn frame |
| **Finder** (rev. 2) | Behavior bar for sort, inline rename and Tab-to-next, and the batch-rename sheet | List view, "Use groups" off and on, a local APFS folder; hands-on only |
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
| `perm_build_ms` (rev. 2) | one column's permutation on the pool, per key type (R46) | ms |
| `first_rows_ms`, `full_load_ms`, `sort_after_load_ms` (rev. 2) | Flat's 255 MB sample, cold and warm, against `app: flat` (R50) | ms |
| `stream_dropped_frames` (rev. 2) | frames dropped while 1M rows stream in, the user flinging (R50) | frames |
| `rename_commit_ms` (rev. 2) | inline rename commit to the drawn re-sorted frame, sorted by name, 1M rows (R51) | ms |
| `rename_preview_ms`, `rename_check_ms`, `rename_apply_ms` (rev. 2) | a keystroke in the find field to the drawn preview column over 1M selected rows; the conflict check; apply of 10k to the re-sorted frame (R53) | ms |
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

## Open questions
- Bayān 0.5.6 leaks every string made per event (lessons 2026-12-18): `text` returns one per new cell. R37's "flat"
  holds only from Bayān 0.5.7 (Lawh 0.2.0's pin); until then the window cache keeps calls to new cells only.
- AX actions back to the app (R43): an `NSAccessibilityElement` subclass with `@exportC` IMPs that record the
  request and post an idle mark, as the close delegate does (`src/kit/platform/macos/close.byn:66-87`). Confirm the
  route in T23a before T23b.
- Whether L019 (AX tree matches nodes) is amended for the grid's virtual AX elements, or the grid's elements get
  their own law (L039). Proposed: amend L019's scope to "nodes and grid elements".
- (rev. 2) The R44–R49 numbers are estimates from memory-bandwidth arithmetic (an O(n) pass over 4 MB of `i32`, radix
  passes skipped by histogram), not measurements: T8b records them headless first; if a fused pass misses 6 ms at
  1M in Bayān, the fallback is to draw the window's rows first (the pass emits the top rows, the frame draws, the
  pass finishes on the pool).
- (rev. 2) Whether the compute pool runs jobs on more than one worker on Bayān 0.5.6 decides whether columns build
  in parallel (R46); the budgets assume one worker.
- (rev. 2) Tie semantics: R47 keeps Dalil's current rule (ties A→Z under either direction). If the owner prefers a
  pure reversal (ties Z→A when descending, as some explorers do), reversal becomes free for every key.
- (rev. 2) A 1M-entry listing is the grid's budget; reading 1M directory entries fast is Dalil's (three calls per
  name today, `entry.byn:44-57`; it needs bulk metadata from Bayān std). R50's Flat comparison uses a CSV so both
  apps do the same work.
- (rev. 2) Group rows (R27, T28) sit in phase 6, after the Dalil handoff (T27), though the prototypes group by
  default in some views; the owner may move T28 earlier.
