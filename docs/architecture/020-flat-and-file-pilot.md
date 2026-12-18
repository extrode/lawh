# 020 — Flat's grid and the File Pilot prototypes: what spec 017 takes from them

Date: 2026-12-18. Documents only: nothing was run, built or opened in a browser. Sources, read only:
- Flat (`~/Developer/extrode.com/flat`), an Avalonia CSV editor on DuckDB with an in-house grid. Paths below are
  relative to that repo. Its README is empty; `docs/architecture.md` is the overview.
- Four File Pilot prototypes (`/tmp/proto-filepilot/*.html`, untrusted downloads), read as text only. `…progressive2`
  and `…progressive3` are byte-identical. Cited as `v1` (`file_pilot_for_macos.html`) and `v2`
  (`file_pilot_for_macos_v2_calm_progressive2.html`).
- Dalil (`~/Developer/extrode.com/dalil`) for its file list, `Arrangement` and rename planner.

Numbered 020: a parallel worker is writing `019-app-api-design.md`.

The spec changes this leads to are in `docs/specs/017-data-grid/` (requirements R44–R58, tasks under "Phase 7").

## 1. How Flat works

| Concern | What Flat does | Where |
|---|---|---|
| Load | `CREATE TABLE data AS SELECT * FROM read_csv(...)` into an in-memory DuckDB per tab, then a schema sniff. The grid binds after the import returns. | `docs/architecture.md:52-53` |
| Warm load | A parse cache: the imported table is written to an encrypted `.duckdb` file keyed by path, size and mtime (1 GB cap), and reopened instead of re-parsing. | `src/Extrode.Flat.App/DuckDbCache.cs:4-40` |
| First frame | Only after the import: `PreloadPages(3)` fetches the first 3 pages synchronously "so initial render has data". Nothing shows while the file loads. | `src/Extrode.Flat.DataGrid/Controls/DataGrid.cs:677`, `Core/PagedDataGridSource.cs:222-230` |
| Virtualize | Fake extent `rowCount × rowHeight`; uniform rows; visible rows and columns only. | `Controls/DataGridPanel.cs:15-17`; `docs/architecture/003-datagrid-spec.md:34-36` |
| Fetch | 1,000-row pages (`WHERE rowid >= a AND rowid < b`, O(1) because rowids follow display order), an LRU of 20 pages (whole file up to 50 pages, else 50 or 80). | `Core/PagedDataGridSource.cs:60-85`; `src/Extrode.Flat.App/DuckDbDataSource.cs:1948-1956` |
| Scroll misses | A miss never blocks the paint: it queues the page at high priority and draws a "pending" placeholder, not NULL. One fetch worker drains a queue; the landing page jumps it. Prefetch follows the velocity of the top row per frame. | `Core/PagedDataGridSource.cs:34-44, 113-121, 172-187`; `docs/todo.md:50` |
| Render | No control per cell: one surface paints the visible window (fills, lines, selection, text). Shaped text (`FormattedText`) is cached by (text, width, kind), cleared whole when full (≥ 2 × the window) instead of an LRU. Coordinates are viewport-relative because Skia's float32 loses precision past about 16.7M px (≈ 600k rows at 28 px). | `Controls/DataGridPanel.cs:19-29, 69-81, 459-493` |
| Sort | `SetSortOrder` materializes a full sorted copy: `CREATE TABLE data_sorted AS SELECT *, ROW_NUMBER() … ORDER BY col`. No index; every column of every row is copied on every sort, off the UI thread (`Task.Run`), cancellable. Edits made while sorted are folded back by rebuilding the base table in original order. | `DuckDbDataSource.cs:2012-2064, 2066-2098`; `Views/Shell/Workspace/Editor/GridView.axaml.cs:528` |
| Filter | A SQL `WHERE` typed by the user, run as a query whose result (capped at 100,000 rows, materialized as `string?[]` rows) replaces the grid's content. | `ViewModels/Workspace/Editor/DocumentViewModel.cs:182, 3151-3180` |
| Select | Sorted, non-overlapping row ranges with binary search; budget < 1 µs per `IsRowSelected`. | `Core/Selection/GridSelection.cs:11, 380`; `docs/performance-checklist.md:178` |
| Edit | The only real control is the one cell being edited, hosted at the edit rect. A cell write patches the cached page in place; undo lives in the grid (`UndoManager`). | `Controls/DataGridPanel.cs:33-35`; `Core/PagedDataGridSource.cs:198-221` |

### Numbers (all from Flat's own docs; none re-measured here)

| What | Number | Where |
|---|---|---|
| The sample | 255 MB CSV, 1,004,894 rows × 28 columns | `docs/specs/002-splice-save/002-plan.md:190` |
| Cold import (`read_csv` CTAS) of the sample | 0.92 s | `docs/specs/001-cache-write-shared-connection/001-plan.md:106` |
| "1M+ rows" | "~1s load" | `docs/status.md:169, 204` |
| Status-bar mock | `Load: 1443ms` for the sample | `docs/todo.md:115` |
| Cache writer after the import | 1.73 s re-parse, cut to 0.79 s (copy from memory) | `001-plan.md:107-108` |
| Owner's claim | "more than a million rows in under a second cold, 300–400 ms warm" | the task brief; no warm number is recorded in the repo |
| Initial render target (not a measurement) | < 200 ms at 1M (Tier 3) | `docs/architecture/003-datagrid-spec.md:588` |
| Sort | **not recorded**: the benchmark plan lists it and never fills it in | `docs/archive/milestones.md:223` |
| Save (splice), one cell / 10k rows | 379–567 ms / 556–764 ms, warm | `002-plan.md:195-199` |
| Startup | < 2 s cold (budget) | `docs/performance-checklist.md:180` |
| Hardware | AMD Ryzen 7 7840HS, Windows (the benchmark numbers) | `docs/performance-checklist.md:168` |

So Flat's "first frame" is its full load: about 0.9–1 s cold and (per the owner) 300–400 ms warm. Its sort copies the
table each time; how long that takes on 1M × 28 is not on record, and its own tests needed seams to avoid "80M-row
sorts" (`git log` 47a1492).

### What Flat learned the hard way
1. **Never block the paint on data.** A synchronous page fetch in the render path stalled the UI; now a miss queues
   and draws a placeholder (`PagedDataGridSource.cs:113-121`).
2. **Pending is not NULL.** A placeholder drawn as NULL flashed "NULL" during fast scroll (`docs/todo.md:50`).
3. **One fetch queue, landing page first.** Parallel `Task.Run` fetches raced for one connection and the page the
   user landed on waited behind stale prefetches (`PagedDataGridSource.cs:34-44`).
4. **Velocity per frame, not per cell.** Per-cell tracking flipped the scroll direction every frame (audit F28,
   `PagedDataGridSource.cs:172-181`).
5. **float32 coordinates break deep rows.** Draw viewport-relative (`DataGridPanel.cs:25-29`). Lawh is safe by
   construction: display-list rects are `i32` window coordinates (`src/kit/ui/render/contract/list.byn:10-14`), so
   the grid must keep row offsets in `f64` (plan "Columns and scroll") and only ever emit window-relative rects.
6. **Sorted copies go stale under edits.** Edits made while sorted had to be folded back into the base table (audit
   C2, `DuckDbDataSource.cs:2066-2098`): a second copy of the data is a second truth.
7. **Moving work off-thread is not free.** A direct async paging contract and removing `Task.Run` around the import
   each regressed large-file loads and were reverted (`docs/performance-checklist.md:154-155, 268`). Measure before
   and after.
8. **Clear, don't LRU, a small text cache** when it is ≥ 2 × the window: one re-shaped frame on overflow, no
   bookkeeping per hit (`DataGridPanel.cs:486-491`).
9. Rejected: UPX (+50 % startup, `docs/performance-checklist.md:338`).

## 2. What to copy, and what to do better

| Topic | Copy from Flat | Do better in Lawh |
|---|---|---|
| Drawing | One surface per band, no control per cell, one real editor control | Already spec 017 (R1, R21). Plus damage rects (R6) and batched glyph runs: Flat repaints the whole surface on every change |
| Shaped text | A cache keyed by text and width, sized to the window | Already R5 and the plan's run cache |
| Data misses | Never block the paint; "pending" ≠ empty | The grid asks the app, which holds every row in memory (Dalil): no misses at all. Rows not yet streamed are simply not in `rowCount` |
| First frame | — | **Stream** (R50): draw the first rows while the listing is still arriving. Flat shows nothing until its import ends |
| Sort | Off the UI thread, cancellable, latest wins | **No data copy.** Sort an `i32` permutation over typed key columns; keep one per column, cached and maintained as rows arrive (R44–R48). Flat copies 28 columns per sort |
| Reverse | — | Free when the key has no ties (walk backward), one O(n) pass when it has (R46). Flat re-sorts |
| Filter | Off the UI thread | A membership bitset composed with the cached order, every row kept (Flat caps at 100k and copies rows as strings) |
| Selection | Sorted ranges, binary search | Same, plus a bitset past 65,536 ranges (R12) and the remap fused into the sort pass (R49) |
| Edits under a sort | — | One truth: the app's rows. The order is only indices, so a rename updates a key and re-merges k rows (R48) |
| Coordinates | Viewport-relative | Band-relative (already, through band nodes) |

## 3. The prototypes: features, tagged for the grid

"Grid" means the `table` control must support it; "app" means Dalil builds it from grid APIs; **v1** is spec 017,
**later** is not. Line numbers are in `v2` unless marked `v1`.

### Details list
| Feature | Prototype | Grid needs | Tag |
|---|---|---|---|
| Columns Name, Size, Kind, Modified; v1 adds Tags | `v2:1843-1852`, `v1:1640-1700` | columns (have) | v1 |
| Name column fills the rest (`minmax(180px, 1fr)`), others fixed 104/104/124 px | `v2:291-303` | a **growing column** (R55) | v1 |
| Sort by header click, again to reverse, arrow ↑/↓ after the title | `v2:1844-1850, 2747` | sort mark (have), **instant sort** (R44) | v1 |
| Folders kept on top, under either direction | `v2:1717-1721` (`keepFoldersOnTop`) | group partition in the order (R47) | v1 |
| Size column with an inline proportional usage bar | `v2:316-317, 1906-1909`; `v1:1690` (toggle) | **cell bar** decoration (R54) | v1 |
| File icon before the name | `v2:1896` | **cell icon** decoration (R54) | v1 |
| Tag colour dots after the name | `v2:221, 1902` | **cell dots** decoration (R54) | v1 |
| Git status letter (M / U), coloured | `v2:1899` | a second look in a cell (styled spans) | later; v1 shows it as its own narrow column |
| Relative-path chip in flattened and search lists | `v2:1898` | styled spans | later; v1 shows a Path column |
| Cloud-download button and compare badge in the name cell | `v2:1900-1901` | clickable cell parts | later |
| Hidden and git-ignored names dimmed (45 %), cut rows dimmed (42 %) | `v2:1897, 310` | `opacity` per row look (R24 + R52) | v1 |
| Mono, dim dates; right-aligned sizes | `v2:320, 1847` | per-column font through `::part(cell-<look>)` (R24) | v1 |
| Group by kind, tag or day, a small uppercase header with a count | `v2:1854-1865, 321, 1920-1922` | group rows (R27) | v1 (R27 was phase 6; see Open) |
| Tree view with disclosure, Miller columns, icon grid | `v2:1892-1895, 1927-1980` | other controls | later |
| Empty state "No items" | `v2:1924` | an empty-grid text | v1 (app overlays a label) |

### Selection and keys
| Feature | Prototype | Grid needs | Tag |
|---|---|---|---|
| Click, ⌘-click toggles, ⇧-click range from the cursor, ⌘A | `v2:2700-2723, 2905-2910` | have (R12) | v1 |
| **↑/↓ move the cursor and keep the selection**; `x` toggles the cursor row | `v2:2952-2963, 2964`, help `v2:2464-2465` | an "arrows don't select" option (R57); `x` is the app's | v1 |
| Cursor drawn as a 2 px accent bar plus a 1 px ring, apart from the selection | `v2:309` | `::part(active)` (have) | v1 |
| Selection dimmed in an inactive pane | `v2:307-308` | `:focus` on selection (have, R24/R25) | v1 |
| Hover background | `v2:306` | have (R40) | v1 |
| Row checkbox shown on hover and on selected rows | `v2:313-314, 1891` | in-cell checkbox | later |
| Type to filter (fuzzy) | `v2:2971-2975, 879-886` | `find` event with the prefix (have, R15); the app filters | v1 |
| Return opens, Space toggles the inspector, ⌫ goes up, ⌘⌫ trashes | `v2:2965-2970, 2942, 2914` | the grid must leave Space, ⌫ and ⌘⌫ to the app | v1 |
| Context menu with pinned actions | `v2:2299` | have (R39) | v1 |
| Drag rows to folders and panes, drop highlight | `v2:1873-1881, 311` | row drag and drop | later (M3) |

### Rename
| Feature | Prototype | Grid needs | Tag |
|---|---|---|---|
| Batch rename (⌘⇧R) over the selection, or every file in the folder when ≤ 1 is selected | `v2:2548-2551` | — | v1 (app) |
| Find and replace, optional regex; prefix; suffix | `v2:2559-2562, 2592-2597` | — | v1 (app; Dalil `src/rename/plan.byn` has it) |
| Template tokens `{name}` `{n}` `{ext}` `{date}` (v1 also `{counter}` `{uid}`) | `v2:2568`, `v1:2214-2218` | — | v1 (app) |
| Case: keep, lower, UPPER, kebab | `v2:2572-2574` | — | v1 (app) |
| Live diff old → new, changed names in the accent colour | `v2:2609-2617` | a **preview column** and **proposed** row and cell looks (R52) | v1 |
| One undo step for the whole batch, a toast after | `v2:2621-2626` | — | v1 (app, Dalil's op log) |
| Inline rename of one name | not in the prototypes; Finder's Return and Windows' F2 | R51 | v1 |

### Look and density
| Feature | Prototype | Grid needs | Tag |
|---|---|---|---|
| Row height 27–28 px; density slider 22–38 px step 2; font 11–15 px | `v2:14`, `v1:2287-2292` | row height from CSS, changed live with the top row kept (R56) | v1 |
| Alternating rows toggle | `v1:843, 1337` | `::part(row-alt)` (have) | v1 |
| Rounded row highlight inset 4 px | `v2:300-302` | `border-radius` and inline margin on `::part(row)` (R24 property list) | v1 |
| Header 24 px, 10.5 px dim text, sticky | `v2:291-298` | have | v1 |
| Four themes (Voidstar, Paper, Obsidian, Graphite) as tokens | `v2:20-110` | have (R24/R25) | v1 |
| "Instant mode": no animations; hover transitions 110 ms otherwise | `v1:842`, `v2:16, 305` | the grid never animates | v1 |
| Inspector / Quick Look preview of the cursor row | `v2:1981-2080` | `select` events (have) | v1 (app) |

## 4. Dalil today, and what the grid must change in it
- **File list.** `List<Entry>` of structs with a `string` name, kind, size, modified (`src/folder/entry.byn:10-17`),
  read with three calls per name (`entry.byn:44-57`).
- **Arrangement.** `key` (name, size, kind, modified), `descending`, `foldersFirst`, `showHidden`, `filter`
  (caseless substring), `groupBy` (none, kind, size) (`src/folder/order.byn:13-22`).
- **Order.** `arranged()` filters, then merge-sorts positions with `comesBefore` (`order.byn:26-84`). Each compare is a
  `naturalCompare` over bytes (`order.byn:100-138`); a sort by kind calls `suffix()`, which allocates a lowercased
  string, per compare (`entry.byn:36-42`), and the filter lowercases every name per call (`order.byn:27, 32`). At
  1M rows that is about 20M compares and, by kind, 40M strings, each leaked on Bayān 0.5.6. Not measured; it is
  seconds, not a frame.
- **Ties.** Under `descending` the key is reversed but ties stay in name order, and folders stay first
  (`entry.byn:22-32`). The grid's order must keep exactly this (R47).
- **Selection** is a `List<string>` of names (`src/pane/pane.byn:13-18`): O(n) per lookup, and it names rows, not
  positions, so it survives a sort for free but costs O(n · k) to draw.
- **Rename.** `src/rename/plan.byn` already plans batch renames: template, find and replace (regex), case modes
  (keep, lower, upper, title, kebab, snake), counter start and width, keep suffix, caseless conflicts, and per-row
  problems (empty, unchanged, duplicate, exists, invalid, bad pattern) (`plan.byn:7-52`).

What moves, in short: Dalil keeps its rows and its `Arrangement`; it adds columnar keys beside `entries` (computed
once per row as it is read) and calls `GridOrder` instead of `arranged()` past a few thousand rows, keeping
`arranged()` as the reference in tests. The rename planner gains a "visible rows only" mode for the preview column.
Who owns what is spelled out in spec 017 R44.

## 5. Budgets set from this (spec 017)
- Sort by a cached key, 1M rows: ≤ 16.7 ms from click to the drawn frame; a fresh key ≤ 100 ms; reversing ≤ one
  frame (R44).
- Load: the first rows drawn before the listing ends; full load and first frame both beat Flat's 0.92 s cold and the
  owner's 300–400 ms warm, measured on the same file on the same machine (R50).
- Batch rename: preview update per keystroke within one frame; apply re-sorts by merging the k renamed rows (R48, R53).

## 6. Open
- No Flat number was re-measured; its benchmark numbers come from a Windows Ryzen machine. The comparison runs Flat
  on the reference Mac (T16a), with its parse cache for the warm case, as AGENTS.md "Fair rivals" asks.
- The owner's 300–400 ms warm figure has no source in Flat's repo; T16a records it.
- Group rows (R27) are in phase 6 (T28), but the prototypes group by default in some views: the owner may want T28
  moved before T27 (the Dalil handoff).
