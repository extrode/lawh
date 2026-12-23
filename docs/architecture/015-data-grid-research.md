# 015 — Data grid research: how Lawh gets a fast grid for Dalil

2026-12-18. Question: build Lawh's virtualized table (M3, Dalil's first ask) ourselves, or port one? Answer: **build it
on Lawh**, taking the techniques below. Natively drawn text with no per-cell objects was the only design that held
every frame at 1M and at 10M rows.

## What Dalil needs

From `dalil/docs/architecture/001-overview.md`, its todo, and the 12-18 handoff: a details list with columns sized
and aligned, sort by column, filter as you type, group by kind or size, hidden-file toggle, selection (click,
⇧-click, ⌘-click, ⌘A, arrows), inline rename, Arabic names and RTL, and File Pilot's speed and memory as the bar.
A file explorer rarely has more than 10^5 rows, but flattened hierarchies and search results can reach 10^6. The
owner set 1M × 30 as the test, with 10M where a candidate can take it.

## Setup

- Everything is under `~/Developer/extrode.com/research/grids/` (outside the repo). `./play.sh list`, `./play.sh <name>`
  (`--10m`, `--rtl`) and `./play.sh all` open the candidates side by side.
- One dataset: `common/data.js` (Swift port `common/Data.swift`). `cell(r, c)` is a pure hash of row and column, so
  every candidate shows the same 1M × 30 table: ints, floats, dates, bools, Latin and Arabic strings, and mixed
  Arabic, digits and Latin in `notes_ar` (BiDi). There is no file to load, so a 10M variant costs nothing.
- The same scroll script everywhere, driven once per frame (CADisplayLink natively, `requestAnimationFrame` on the
  web): **fling**, 24 000 pt/s decaying 0.95 a frame for 2.5 s; **drag**, the scrollbar thumb dragged top to bottom
  in 2 s, so each frame lands about 8 000 rows further and every visible row is new.
- The same operations: sort `amount` descending; filter `city_ar == "القاهرة"` (1/12 of the rows); clear the
  filter; edit one cell; widen one column; move one column. Each is timed until the frame it causes is drawn.
- Machine: MacBook Pro M1 Max, macOS 26.6, 60 Hz display (16.7 ms frames), window 1400 × 900 pt.
- Scripts, kept in this repo: `scripts/research/grid-bench/native-bench.sh` (native),
  `web-serve.sh` and `web-bench.mjs` (web, Playwright's Chromium driven over CDP).

## Numbers (1M rows × 30, 60 Hz)

"Dropped" counts vsyncs missed during the run, measured by each app: a frame of d ms misses round(d / 16.7) − 1
vsyncs. Fling lasts 150 vsyncs and drag 120 (the drag count can pass 120 when the last frame runs long). The
AppKit and SwiftUI rows are from the second run (2026-12-18, `native-bench.sh` with this counting).

| Candidate | First paint | Fling p50 / p99, dropped | Drag p50 / p99, dropped | Sort | Filter | Edit | Resize | Move | Peak memory |
|---|---|---|---|---|---|---|---|---|---|
| **CoreText prototype** (own design, Swift) | 0.31 s warm | 16.7 / 16.7 ms, **1** | 16.7 / 16.7 ms, **0** | 168 ms | 11 ms | 8 ms | 9 ms | 8–17 ms | 151 MB |
| CoreText prototype, **10M** rows | 0.35 s | 16.7 / 16.7 ms, 0 | 16.7 / 16.7 ms, 0 | 1.8 s | 38 ms | 9 ms | 8 ms | 8 ms | 241 MB |
| egui `TableBuilder` (Rust) | 0.17 s | 10 / 17 ms, 3 | 10 / 14 ms, 0 | – | – | – | – | – | 109 MB |
| egui, 10M | 0.16 s | 10 / 16 ms, 4 | 12 / 14 ms, 0 | – | – | – | – | – | – |
| NSTableView, view-based (NSTableCellView, Auto Layout) | 0.8 s | 16.7 / 107 ms, 41 | 105 / 117 ms, **101** | 571 ms | 444 ms | 1.5 ms | 50 ms | 30 ms | 283 MB |
| NSTableView, frame-based NSTextField cells | 0.7 s | 16.7 / 78 ms, 30 | 74 / 93 ms, **94** | 350 ms | 202 ms | 1.9 ms | 46 ms | 26 ms | 148 MB |
| NSTableView, frame-based cells, 10M | 0.8 s | 16.7 / 82 ms, 27 | 76 / 92 ms, **96** | 1.9 s | 231 ms | 1.9 ms | 56 ms | 29 ms | 275 MB |
| SwiftUI `Table`, **100k** rows (1M did not finish in 5 min) | 1.4 s | 16.7 / 229 ms, 60 | 235 / 301 ms, **123** | 35 s | 10 s | 100 ms | – | 31 ms | 477 MB |
| Web: **Glide Data Grid** 6 (canvas, computed cells) | 0.15 s | 16.7 / 16.8 ms, **0** | 16.7 / 16.8 ms, **0** | 398 ms | 32 ms | 31 ms | 32 ms | 32 ms | 234 MB (heap 14 MB) |
| Web: RevoGrid 4.35 | 2.1 s | 16.7 / 16.8 ms, 0 | 16.7 / 16.8 ms, 0 | 1.39 s | invalid (0 rows) | 22 ms | 34 ms | 32 ms | 1.79 GB |
| Web: Perspective 3.8 (WASM) | 10.7 s | 16.7 / 16.8 ms, 0 | 16.7 / 16.8 ms, 0 | 1.32 s | 248 ms | 30 ms | – | 1.40 s | 2.72 GB |
| Web: SlickGrid 5 | 2.2 s | 16.7 / 16.8 ms, 0 | 16.7 / 33 ms, 8 | 1.73 s | 111 ms | 176 ms | 33 ms | 32 ms | 2.32 GB |
| Web: AG Grid Community 33 | 2.8 s | 16.7 / 33 ms, 6 | 33 / 83 ms, **65** | 6.4 s | 905 ms | 27 ms | 32 ms | 33 ms | 2.30 GB |
| Web: Handsontable 15, TanStack Table 8 | did not finish at 1M (see below) | | | | | | | | |

Notes on the numbers:

- First paint is process start to the first drawn frame. A freshly built binary's first launch adds about 1 s (the
  system scans it); the table uses warm runs.
- egui's frames are not paced to vsync (eframe redraws as fast as it is asked), so its p50 sits under 16.7 ms. Its
  table shows the same 30 columns, but only 3 kinds of data (id, Arabic city, number), and it has no sort, filter,
  edit or column move: those would be app code over an index array, as in the prototype.
- Edit, resize and move time only the commit and its drawn frame. No keystroke is typed into an editor.
- NSTableView's sort and filter time is mostly `reloadData`, not the sort: the same index-array sort costs 168 ms in
  the prototype. Its fling holds 60 fps while rows trickle in and drops frames once whole screens change; the drag
  changes every visible row every frame and runs at 6–10 fps. That is the cost of a view per cell (about 500
  live cells on screen), even with reuse.
- SwiftUI `Table` diffs its whole row array on every change: 33 s to sort 100k rows. It is not a candidate at this size.
- Raw JSON: run the scripts; each prints one line per candidate.

### Not measured, and why

- **Web grids, how they ran.** Production build (`vite build`, served by `vite preview`), Chrome for Testing,
  headed, run 2026-12-18T17:05-web in `benchmarks/runs/2026-12-18-grid.jsonl`. Each grid is set up the way its docs
  advise for large data (AG Grid: `rowBuffer` 10, `animateRows` off; SlickGrid: DataView `inlineFilters`; Glide:
  cells computed on demand, no row objects). Every row records a probe after sort and filter (rows shown, amount of
  the first row), so an operation that silently did nothing is visible. Each run was taken once (n = 1).
  - Frame times are main-thread `requestAnimationFrame` intervals, and the page's renderer RSS is reported as its
    memory. The compositor can still show blank tiles while rAF holds 60 fps; that was not measured.
  - At 1M rows every grid hits Chrome's maximum element height of about 16.7M px and scales its scrollbar. The drag
    still reached the bottom (`drag_reach` 1).
  - Operations are timed from the API call to two frames later, which is about 32 ms at minimum. Times near 32 ms
    therefore mean "next frame".
  - **RevoGrid's filter at 1M is invalid.** The same filter gave 772 rows at 10k but 0 rows at 1M, so its 12 ms is
    not a filter time.
  - **Handsontable** did not reach its first paint within the 15-minute cap at 1M (it took 0.27 s at 10k).
  - **TanStack Table** had not finished after more than 10 minutes in the earlier 1M run, and was not retried. Its
    `getCoreRowModel` builds a Row object for each of the 1M rows. At 10k both ran (smoke run, not kept): TanStack painted first in 0.13 s, dropped 0 frames
    and sorted in 60 ms; Handsontable painted first in 0.27 s and dropped 33 frames on the drag.
  - Install: the npm registry ran at 3–40 KiB/s and timed pnpm out on esbuild's binary, Handsontable and
    Perspective. Those three tarballs were fetched with resumable curl, their shasums checked against the registry,
    and installed through `pnpm-workspace.yaml` overrides (`grids/vendor/`).
  - Glide is the only web grid that matches the native prototype on every scroll number while staying small (14 MB
    JS heap). It does so with the prototype's design: a canvas, cells from a `(col, row)` callback, and no row objects.
    Its AX tree has a hidden ARIA grid (28 rows). It has no RTL mode.
- **Zed `uniform_list` (gpui).** Not built: gpui needs Zed's Metal shader build. Its technique is fully
  represented by egui and the prototype: uniform row height, so offset → visible range is O(1), and only that range
  is built each frame.
- **Lawh itself.** Today's `UiList` (`src/kit/ui/control/list.byn`) is one column; no 30-column table exists to
  measure yet. The prototype's design is what the Lawh grid would be.
- **VoiceOver.** Not driven: VoiceOver needs a person. What exists: NSTableView and SwiftUI Table are full AX
  tables. The prototype and egui expose nothing per cell (egui has AccessKit, but its table cells come out as loose
  labels). On the web, AG Grid, SlickGrid and Handsontable emit ARIA grid roles; Glide keeps a hidden ARIA table
  beside its canvas.
- **RTL and Arabic, native: checked by eye** (`RTL=1`, the right edge of a 1400 × 900 window, row 0 at the top):

  | CoreText prototype | NSTableView |
  |---|---|
  | ![CoreText prototype, RTL](../assets/research/grid-rtl-coretext.png) | ![NSTableView, RTL](../assets/research/grid-rtl-nstableview.png) |

  - **Arabic is joined** in both, because both shape with CoreText: الدار البيضاء, عائشة الكعبي.
  - **Columns are mirrored** in both: `id` is the rightmost column, then `name_ar`, `name_en`, `city_ar`.
  - **Frozen column on the right:** the prototype keeps `id` pinned at the right edge while columns scroll under
    it. NSTableView has no frozen columns, so `id` scrolls away.
  - **Faults found.** The prototype's header titles were left-aligned in RTL; fixed (they now start at the right
    edge, shot retaken). It aligns numbers to the left (end) edge in RTL, a deliberate choice, so `id` values sit
    left of a right-aligned title. NSTableView has three faults:
    a mirrored table opens at x = 0, which is its last column (`m29`), so the app has to call
    `scrollColumnToVisible(0)` after the first layout; its headers stay left-aligned; and `.natural` alignment
    follows each string's own direction, so `Nora Saleh` sits left and `نور الشمري` right in neighboring cells.
  - egui has no complex-script shaping or BiDi (a known upstream limitation), so its Arabic comes out unjoined. It
    was not screenshotted.
- **RTL, web:** see the web rows below.

## Candidates

| Candidate | License | Port to Bayān? | Verdict |
|---|---|---|---|
| Glide Data Grid | MIT | Ideas only (TS + React) | Its techniques are the right ones: tiled canvas, damage regions, a `getCellContent(col, row)` callback and no row objects. |
| AG Grid Community | MIT (Enterprise is commercial) | Ideas only | Its features set the bar: pinning, column state, an editing model, keyboard navigation. It is DOM-based and heavy. |
| FINOS Perspective | Apache-2.0 | Ideas only (C++/Rust WASM engine) | A columnar engine with group-by and pivots, which is more than Dalil needs. Its `regular-table` pages data in by viewport. |
| SlickGrid | MIT | Ideas only | The classic DOM row-recycling design: a DataView keeps an index array over the items. Small and readable. |
| RevoGrid | MIT | Ideas only | Viewport row and column virtualization with RTL. |
| TanStack Table + Virtual | MIT | Ideas only | Headless: the row model (sort, filter, group as pure functions) is split from the virtualizer. That split matches Lawh's headless-first design. |
| Handsontable | Commercial / non-commercial key | Reference only | Spreadsheet editing UX and RTL. Do not copy code. |
| egui `TableBuilder` | MIT / Apache-2.0 | Rust; nothing to link | Immediate mode with a uniform row height: it built a 10M-row frame in about 10 ms. No Arabic shaping and no AX table. |
| Zed `uniform_list` (gpui) | Apache-2.0 (gpui) | Rust; ideas only | The same O(1) range technique, drawn on the GPU. |
| NSTableView | Apple | Not portable | Gives AX, editing, reorder and RTL for free, but a view per cell cannot keep up with fast scrolling. It is the reference for behaviour, not for speed. |
| SwiftUI Table | Apple | Not portable | Too slow past 10^5 rows. |
| **Own, on Lawh** | ISL-NC (ours) | Native | Prototype: 0 dropped frames at 10M rows, filter in 11 ms. |

## Recommendation: build it on Lawh

A port is not possible, because no candidate is in Bayān and the useful ones are JavaScript or Rust. It is also not
needed: the fastest grids measured were the simplest ones. On the web, Glide (a canvas fed by a cell callback) held
every frame at 1M with a 14 MB heap, while the row-object grids (AG Grid, SlickGrid, RevoGrid, Perspective) took
2–11 s to first paint and 1.8–2.7 GB. Natively, the CoreText prototype did the same. It draws the visible cells straight into one surface each
frame, with no per-cell objects. Lawh already draws its own text with CoreText (Linux: its own shaping), already
has a pooled virtual `UiList`, and already has a `canvas` control. Take these techniques:

1. **Uniform row height and an O(1) range.** offset / rowHeight gives the first row. No measuring pass, and 10M rows
   costs the same as 1M. Variable height, if it is ever needed, uses a Fenwick tree of heights (still O(log n)).
2. **Row and column virtualization.** Lay out and draw only visible rows × visible columns, plus overscan (UiList's
   4 rows). Column x-offsets are a prefix sum, and a binary search on scrollX finds the first visible column.
3. **No node per cell.** A grid is one node, or one per visible row at most. It draws cells as display-list text
   runs, like the prototype's single view, not like NSTableView's 500 views. An editor is the only node at cell level:
   one `TextField` overlaid on the edited cell.
4. **Columnar data behind a callback.** The app implements something like `IRows`: `count` plus `text(row, col)`
   (or a typed cell). It never hands over row objects. Sort and filter produce an **index array** (`List<i32>`) over
   the source. They run headless in the app (Dalil's `folder.Arrangement` already does) or in a kit helper, and on a
   `kit.ui.run` task above about 100k rows.
5. **A shaped-text cache keyed by string.** Data columns repeat values (cities, kinds, extensions). Cache shaped
   runs in a small LRU (about 4k entries), so a fling reshapes only new strings. The prototype did not cache and
   still held 16.7 ms, so this is headroom for Bayān's slower string path (it leaks strings until 0.5.7).
6. **Tiled raster only if needed.** Glide's damage tiles and blitting the scrolled part pay off in a browser. Lawh's
   frame is already cheap at 1M (see `budget/`); measure before adding tiles.
7. **Frozen columns and RTL as layout, not special cases.** Frozen columns are drawn last at a fixed x. RTL mirrors
   the x of every column (`x' = width − x − w`), and the frozen column moves to the right edge. Number cells align to
   the end edge in both directions: the right in LTR, the left in RTL, as Excel and Numbers do and as the
   prototype does (spec 017 R26).
8. **AX table from the visible range.** Expose `NSAccessibilityTable` with `accessibilityRowCount` = count and
   row/cell elements made on demand for the visible range, the way NSTableView does. Lawh's `kit.ui.access` already
   builds an AX tree; the grid adds the table, row, cell and column-header roles.

## Budgets for Lawh's grid

Set by the best native numbers above (CoreText prototype, egui), on an M1 Max at 60 Hz, 1M × 30, window 1400 × 900:

| Measure | Budget |
|---|---|
| Fling and scrollbar drag | 0 dropped frames in the scripted runs; p99 frame ≤ 16.7 ms at 60 Hz and ≤ 8.3 ms of work at 120 Hz |
| Frame work for a full new screen (drag) | ≤ 8 ms (half a 60 Hz frame) |
| First paint, 1M rows | ≤ 350 ms from process start (warm) |
| Sort 1M rows, one numeric key | ≤ 200 ms, off the UI thread; ≤ 2 s at 10M |
| Filter 1M rows, one equality | ≤ 20 ms (≤ 50 ms at 10M) |
| Edit commit to drawn frame | ≤ 10 ms |
| Column resize or move to drawn frame | ≤ 10 ms per step |
| Peak memory, grid overhead above the app's data | ≤ 32 MB at 1M rows (the index array is 4 MB); the whole prototype peaked at 151 MB including two sort arrays |
| 10M rows | Same frame budgets as 1M |
| RTL/Arabic | Arabic shaped and joined, BiDi `notes_ar` in visual order, columns mirrored, frozen column on the trailing side |
| VoiceOver | Reads table, row and column headers and cell values; ↑↓←→ move by cell |

## Plan

1. **Spec 017 (the first concrete step):** write `docs/specs/017-data-grid/017-spec.md` from this note (015 is
   taken by bidi-input). The API extends
   `IRows` to `ICells`: `count`, `text(row, col)`, an optional `kind(col)` for alignment, and a column model (width,
   order, frozen, sort indicator). List Dalil's behaviours as requirements, and the budgets above as the acceptance
   numbers. Then port `grids/common/Data.swift`'s `cell(r, c)` to a Bayān bench fixture under `tests/`, so the
   budgets are checked by `scripts/budget-macos.sh`.
2. **Draw path:** a `table` control as one node that draws visible rows × columns as text runs, plus header and
   frozen column, scroll from the existing `scroll` control. Gate: the 1M/10M drag and fling budgets in a driven
   window (`driver-scroll-macos.sh` pattern).
3. **Columns:** resize and move by dragging the header, sort indicator click sends an event to the app, RTL
   mirroring. Gate: goldens for LTR and RTL, and the resize and move budgets.
4. **Selection and keys:** reuse `UiList`'s active/anchor model and keys, and add ⌘-click and ⌘A, then cell focus.
5. **Editing:** one overlaid `TextField`; Return commits and Esc cancels. Dalil's inline rename uses it.
6. **Accessibility:** AX table, rows and cells for the visible range. Gate: AX tree test plus one manual VoiceOver
   pass.
7. **Groups:** section header rows (Dalil's group by kind or size) as rows of a second kind with their own height.
   Fenwick heights only if two heights cannot stay O(1).
8. **Linux:** the same draw path through Lawh's Linux text backend.

## Re-running

```
scripts/research/grid-bench/native-bench.sh 1000000              # all native candidates
scripts/research/grid-bench/native-bench.sh 10000000 coretext-proto egui
scripts/research/grid-bench/web-serve.sh &                       # then:
node scripts/research/grid-bench/web-bench.mjs [ag-grid glide …] [--rows=10m] [--rtl]
~/Developer/extrode.com/research/grids/play.sh all                           # try them by hand
```

The screen must be awake and unlocked (see `docs/lessons/for-ai.md`): the bench drives real windows.
