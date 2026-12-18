# 009 — Visible-first sort: the right first screen at once, the full order in the background

Date: 2026-12-18. Status: accepted (owner's direction). Neon's review (NO-GO, five points) and second
re-review (NO-GO, two points) are answered at the end; the fixes are **reviewed: GO (2026-12-19)**. Spec 017 R44, R46, R48, R58; plan "Visible-first sort";
tasks T8d, T9b, T9c, T10d, T23c.

## Context

After the third review, a fresh text sort where all but a few names share ~24 key bytes past the column's common
prefix is estimated at ≈ 180 ms at 1M and ≈ 2.1 s at 10M (R46 "Build"), over R44's text row (≤ 150 ms, ≤ 2 s). Even
inside R44, a fresh sort at 10M takes up to 1–2 s, during which the old order stays on screen. The owner: "mostly
acceptable, because how often does a user have 1M files in one folder? But can't we run the sort async on a fiber,
sort what's visible first, and let the rest come later?"

A screen shows about 50 rows. The rows a click must show are the k smallest (or largest) of the new order, k ≈ one
screen plus overscan; finding them is a selection problem, one pass over the keys, not a sort.

## Decision

Visible-first is the **default** for a fresh key above the sync threshold, not a fallback.

1. **Show the right rows first.** On a header click for a column with no cached order (R46), `GridOrder` computes
   the first screen of the new order by partial selection and the grid shows it as a provisional view:
   - **Method: a bounded heap, one pass over every row.** Each row is compared once against the heap's worst by
     (group ascending, key in the sort's direction, tie rank ascending), R47's order, and only better rows enter
     the heap (k ≤ 128, so ≤ 7 compares). Filter bits are tested and kept rows and group codes counted in the same
     pass, which gives `count` (kept rows plus group headers) and `before` (the anchor row's view row). Chunks (R45)
     are **visited** in order of their key bound (min for ascending, max for descending, kept at freeze), which
     fills the heap with good rows early so later rows fail the first compare; the visit order never changes the
     result. A chunk is **skipped** whole only with no filter, no grouping and no anchor row (then `count` is n
     and `before` is not needed), when its bound can't beat the heap's worst: the bound ignores the group, the
     filter and the anchor's count, so skipping is wrong in any other case (review point 1). Text
     compares the `u64` prefix lane and reads arena bytes only when a prefix ties with the heap's worst. MSD on the
     top bucket was rejected: names sharing their first bytes put every row in one bucket, while the heap does not
     care how keys are spread.
   - **Where the first screen is: Finder's rule, chosen over keeping the scroll fraction.** The anchor row is the
     editor's row when the editor is open, else the active row when there is a selection (review point 3). It keeps
     its screen position if it was on screen, else it is revealed a third from the top; the screen around it is
     found in the same pass, with two heaps (the a rows just before it, the b rows just after it) and a count of the
     rows before it, which gives its exact view row. Without an anchor the view jumps to the top.
     Keeping the scroll fraction was rejected: after a sort the rows at 37% have nothing to do with the rows that
     were there, so the user loses their place either way, and the fraction is costlier to compute (a rank-range
     select).
   - **Budget.** One sequential read of about 9 bytes a row (key lane, group code, filter bit): ≈ 4–5 ms at 1M in
     Bayān; ≈ 25 ms at 10M. Text whose prefix lane can't decide (most names sharing more than 8 key bytes) needs an
     arena compare a row, one sequential arena read: ≈ 25 ms at 1M and ≈ 0.15 s at 10M.
   - **Inline or pool (review point 4).** The pass runs inline, drawn in the click's frame, only when n × the key
     type's **measured** worst-case rate (T8d records ns a row for number, code, text by prefix and text by arena)
     is ≤ 6 ms, half of spec 013's 12 ms handler budget; else it is the first pool job, drawn in the second frame
     (≤ 33 ms). Text is rated by its arena rate, since the case where most names share a prefix can't be told
     before the pass. By the estimates: numbers and codes inline up to ≈ 1.2M rows, text up to ≈ 250k.
2. **Finish on the compute pool, on a snapshot, then catch up** (review point 2). The full build (R46) runs as a
   `serveCompute` job right after, over the frozen chunks at the click (n₀ rows; R45's chunk-handle snapshot).
   While a listing streams: R48's 100 ms ticks never cancel it (only a newer sort does); the tick reorders of the
   column being built are suppressed (it has no order yet, and the provisional view stays at n₀ rows); the tie
   column's slab the build packed its ranks against is pinned until its gather (a tie merge writes a new slab and
   rewrites `tieRank`, so the old slab must not be reused under it); key changes to rows < n₀ are queued.
   **`tieRank` is never rewritten while a pass reads it** (second re-review, point 1): `tieRank` is one buffer, and
   the first-screen pass and the build's pack read it, while a tie merge (a tick or a rename) rewrites it in place.
   `GridOrder`, which starts every job from the UI thread, keeps them apart: no tie merge starts while a
   first-screen pass or a pack runs, and neither starts while a tie merge is in flight (it waits for that merge to
   land). n₀ is the rows in the tie column's order when the pack starts, so every rank it reads is < n₀ and
   indexes the pinned slab; rows frozen after that join through the catch-up merge. Chosen over a second,
   immutable `tieRank` (4 B a row, 4 MB at 1M and 40 MB at 10M, plus a full copy per tie merge): it costs no
   memory, only time while a listing streams, at most one tie merge's wait before a first screen (≈ 10 ms at 1M,
   ≈ 0.1 s at 10M) and one pack's delay of a tick (≈ 10 ms at 1M, ≈ 0.1 s at 10M), never with a settled listing. When the
   build ends, one chained R48 merge adds the chunks frozen since n₀ (their pending run) and applies the queued key
   changes, and only then does the final `gridReorder` land, so the landed order is a fresh sort of the current
   frozen keys (L055). Tie merges keep existing rows' relative order (R48), so ranks packed at n₀ stay valid.
   The build is **cancellable by a newer sort**: `GridOrder` keeps a sort generation in an `Arc<Atomic<i64>>` that the job's
   input shares (as `TaskProgress` is shared today, `src/kit/ui/run/task.byn:41-50`); the job reads it once per
   64k rows and per bucket and returns null when it changed, so a newer click waits ≤ ~1 ms for the pool, and the
   `Task`'s `.replace` policy drops a stale result anyway (L032). The job reports its progress (rows placed) through
   `TaskProgress`. A click on the same header to **reverse** while the build runs does not cancel it (the `asc`
   slab serves both directions, R47); only the first screen is recomputed for the new direction. Holds by view row
   (a top, active or anchor row on a placeholder, selections and key moves on pending rows) name positions in the
   old direction, and groups and ties keep their order under reversal, so the new positions are not a mirror:
   on a mid-build reversal they are **dropped** (second re-review, point 2). Model-id and hidden-id selections
   stay; the provisional viewport is recomputed from the anchor row (editor's, else active, if it has a model id),
   else the top.
3. **Results land as one atomic `gridReorder`** (R58): the first screen lands as one provisional reorder, the full
   order as one final reorder. At each landing the anchor, active, editor and top rows are mapped from their
   current model ids (R58), so nothing the user did in between is undone. A row the user reached on a placeholder
   has no model id yet: the top row (with its offset), the active row and the anchor are then kept **by view row**,
   which the final order fills (review point 3). When the user has not scrolled, the final
   landing changes no pixel: the first screen was already correct.
4. **While the full sort runs** (the provisional view):
   - **Scroll bar:** the final geometry at once. The row count is unchanged (or the filter's kept count plus group
     headers, both counted in the first pass), and the thumb sits at the first screen's exact view row. No
     progress is drawn in the scroll bar.
   - **Scrolling past the known rows: placeholders, never a block.** Spec 013 forbids blocking input. Rows outside
     the first screen draw as placeholder rows (row fill and grid lines, no text), with one muted "Sorting…" label
     (catalog string) centred on the visible placeholder area. When the final order lands they fill in place,
     with no jump.
   - **Header sort mark:** final at once (column and direction). After 300 ms (spec 013 R7's busy delay) a small
     progress indicator appears beside it, gone at the landing.
   - **Selection:** kept by model id (R58). Rows selected before the sort and lying in the first screen show
     selected at once; the rest are held as **hidden ids** and reappear at the landing. The hidden ids are part of
     the selection for R12's rules (review point 3): a plain click, ⌘A, Esc or a plain arrow key replaces the
     selection and clears them; ⌘-click toggles one row and keeps them; ⇧-click and ⇧-arrows extend from the
     anchor as in the final order and keep selected rows outside the extended range. A range or a key move that
     ends on a placeholder row is held as view rows and resolved to model ids at the landing.
   - **Typing to select** (R15): the prefix is kept and `find` is posted when the order lands (the app needs the
     order to answer it). **Page Down, arrows, Home/End** move by view rows as always, onto placeholders if need be
     (held as above). **Copy and drag** of rows, which need view order, run at the landing.
   - **Accessibility** (review point 5)**:** the row count stays the same. A placeholder row's primary cell (the
     first column in display order) reads "Sorting" (localized); its other cells are empty, so VoiceOver says it
     once a row, not once a cell. The header's sort direction changes at once. "Sorted by Name" (localized) is
     announced at the landing only if the busy mark was shown (the sort took over 300 ms) or the AX focus or the
     VoiceOver cursor was on a pending row; otherwise the header change is enough.
5. **Small listings sort synchronously.** At or under `gridSyncSortRows` = 50,000 rows, or when T8b's measured rate
   puts the full build under 6 ms (the frame's sort share, leaving R35's 8 ms for new cells), the full sort runs
   inline in the click's frame, with no provisional view, placeholders or announcement, so there is no flash. A cached
   key is always the R49 fast path. Visible-first applies only to a fresh (or stale) key above the threshold.
6. **Budget (R44, R46).** First screen ≤ 16.7 ms at 1M for numbers and codes, ≤ 33 ms for text at 1M and for any
   column at 10M (the shared-prefix text exception above, ≈ 0.15 s at 10M); the full order in the background within R44's existing rows. The 180 ms / 2.1 s worst case of
   the third review now delays only the background finish, which the owner accepts.

## Cost

- **Work:** one extra pass over the key column per fresh sort, ≈ 4–5 ms at 1M and ≈ 25 ms at 10M in Bayān: about
  7% of a fresh number build at 1M, 3% for text, 2–4% at 10M. Two reorders per fresh sort instead of one (each
  ≈ 0.1 ms plus the R58 mapping). A reversal during a build costs one more first-screen pass, not a rebuild.
- **Memory:** the heaps (≤ 2 × 128 entries × 16 B = 4 KB), the chunk visit order (≤ 2,500 × 8 B = 20 KB at 10M),
  and the provisional view's ≤ 256 model ids, all made once per `GridOrder` and reused: ≈ 25 KB, nothing per row.
  The full build's slab was already taken before the old order was released (R46), so visible-first adds nothing
  there.
- **Code:** a `firstScreen` entry point and a progress state in `GridOrder`, `RowKind.pending`, placeholder paint,
  the held key moves and type-select, the announcement note in the AX publisher.

## Compared

| | First correct screen | Rest | While sorting |
|---|---|---|---|
| **Lawh (this)** | ≤ 16.7 ms at 1M, ≤ 33 ms at 10M | background, R44's rows, cancellable | final scroll bar and sort mark, placeholders below the first screen, everything usable |
| **Flat** | at the end of the full sort | — | `SetSortOrder` copies every column of every row into a sorted table off the UI thread, cancellable, latest wins (doc 020 §1, `DuckDbDataSource.cs:2012-2064`); the old order shows meanwhile; its sort time is not recorded (doc 020 line 42) |
| **Finder** | at the end of its sort (no visible-first known) | — | jumps to the top and keeps the selection visible, the rule chosen here; its large-folder timing is checked in hands-on 7 and 12 |

## Consequences

- R44's table gains a first-screen row and its fresh rows become "full order, background"; R36's sort line
  follows. R46's build gains the cancellation check and progress. R58 gains the provisional reorder.
- `GridOrder` keeps its API (`sort`, `filter`, `remap` of T8; `arrange` and `view` of revision 2) and adds
  `firstScreen` and `sortState`. T8's inline code (lead-api-if08) needs no change to ship. T8d adds the
  selection pass over the same key access T8 uses.
- `RowKind` gains `.pending` (`src/kit/ui/control/grid.byn:57-60`). `ICells` is not asked for pending rows.
- Open for review: a rank-range window job (select the ranks under a deep scroll) if hands-on 12 shows placeholders
  for too long at 10M.

## Review (Neon, 2026-12-18): NO-GO, five points; response

Each point was checked against this record and the plan's "Visible-first sort" as merged (977c0a6).

| # | Point | Verdict | Fix | Where Neon is wrong |
|---|---|---|---|---|
| 1 | Chunk skipping breaks `count`, `before` and group order | **Valid** (High). The skip used the key bound alone, while the heap compares the group first, and a skipped chunk's rows were not counted | One pass over every row by (group ASC, key in direction, tie rank ASC); chunks visited by bound (order only); skipped only with no filter, no grouping and no anchor. Decision 1, plan, R44, T8d | The compare order was already R47's (group, key, tie rank). Scanning everything loses no budget: the 4–5 ms and 25 ms were already a full pass. Per-chunk (minGroup, bound) plus group counts was not taken: it still can't give `before` or a filtered `count` |
| 2 | Streaming during a background build | **Valid** (High). The documents never said what a tick does to a running build | Neon's fix taken: finish on the n₀ snapshot, no tick reorders of that column meanwhile, one chained R48 merge of the chunks frozen since n₀ before the final reorder. Two additions: the tie column's slab is pinned until the gather, and key changes are queued for the same merge. Decision 2, R46, R48, plan, T9c | Nothing said a tick cancels the build (only a newer sort bumps the generation), so the starvation was a gap, not a stated behavior. The real hazard Neon missed: a tie merge during the build replaces the tie column's slab and rewrites `tieRank`, so the gather would map ranks through the wrong order |
| 3 | Races in the provisional view | **Valid** (High), all three | Top, active and anchor rows on a placeholder are kept by view row; hidden ids follow R12 (plain click clears, ⌘-click keeps); the anchor is the editor's row when the editor is open. Decision 1, 3, 4, R58, plan, T10d | One more fix in the same place: the plan said a pre-sort selected row outside the first screen "keeps the view row", which would show the old view row selected; it is now a hidden id |
| 4 | Inline cutoff "≤ 6 ms (≈ 2M rows)" | **Valid** (Medium). 6 ms at 4–5 ms a million is ≈ 1.2–1.5M, and shared-prefix text costs ≈ 25 ms at 1M inline, over spec 013's 12 ms | Cutoff from T8d's measured rate per key type; text rated by its arena rate (≈ 250k by the estimate); R44's 1M first-screen row for text becomes ≤ 33 ms. Decision 1, 6, R44, plan, T8d | Nothing |
| 5 | AX noise | **Valid** (Medium) | "Sorting" on the primary cell only; the announcement only after the busy mark or when AX focus touched a pending row. Decision 4, plan, T23c | Nothing |

## Second re-review (Neon, 2026-12-18): NO-GO, one high and one low point; response

| # | Point | Verdict | Fix | Where Neon is wrong |
|---|---|---|---|---|
| 1 | The pack reads `tieRank` while a tie merge rewrites it in place; pinning the slab protects only the gather | **Valid** (High) | Option "hold": no tie merge (tick or rename) starts while a first-screen pass or a pack reads `tieRank`, and those wait for a tie merge in flight; n₀ is fixed when the pack starts. Memory: none (the double buffer would cost 4 B a row, 40 MB at 10M). Time: only while streaming, ≤ one tie merge or one pack (≈ 10 ms at 1M, ≈ 0.1 s at 10M). Decision 2, R46, R48, plan, T9c | Nothing on the race. It is wider than the pack, though: the first-screen pass compares tie ranks too, inline on the UI thread at 1M, so it is held the same way |
| 2 | A mid-build reversal leaves view-row holds from the old direction | **Valid** (Low) | View-row holds dropped on a mid-build reversal; model-id and hidden-id selections kept; provisional viewport recomputed from the anchor, else the top. Decision 2, R58, plan, T10d | Nothing. The holds can't be mirrored instead: groups and the tie key keep their order under reversal (R47) |

## Final review (Neon, 2026-12-19): GO, with two conditions

- **Never block-wait on the UI thread.** "Waits for that merge to land" is a deferral: the waiting first-screen pass
  runs in the tie merge's landing callback. A blocking wait would deadlock, because the merge lands on the UI thread.
- **No starvation.** When a tie merge lands, `GridOrder` runs a waiting first-screen pass or pack before the next
  tick's tie merge. Both are finite, so neither starves the other. T9c's job trace checks this order.
