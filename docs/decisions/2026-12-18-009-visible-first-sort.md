# 009 — Visible-first sort: the right first screen at once, the full order in the background

Date: 2026-12-18. Status: accepted (owner's direction; the design below is **pending review** by Neon). Spec 017
R44, R46, R58; plan "Visible-first sort"; tasks T8d, T9b, T10d, T23c.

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
   - **Method: a bounded heap, one pass.** Chunks (R45) are visited in order of their bound (min for ascending, max
     for descending, kept at freeze); a chunk whose bound can't beat the heap's worst entry is skipped whole, so a
     column already in (or against) arrival order costs a few chunks. In a visited chunk each row is compared once
     against the heap's worst (group, key, tie rank), and only better rows enter the heap (k ≤ 128, so ≤ 7 compares).
     Filter bits are tested in the same pass, and the `u8` group codes are counted for the header rows. Text
     compares the `u64` prefix lane and reads arena bytes only when a prefix ties with the heap's worst. MSD on the
     top bucket was rejected: names sharing their first bytes put every row in one bucket, while the heap does not
     care how keys are spread.
   - **Where the first screen is: Finder's rule, chosen over keeping the scroll fraction.** With a selection, the
     active row keeps its screen position if it was on screen, else it is revealed a third from the top; the screen
     around it is found in the same pass, with two heaps (the a rows just before it, the b rows just after it) and a
     count of the rows before it, which gives its exact view row. Without a selection the view jumps to the top.
     Keeping the scroll fraction was rejected: after a sort the rows at 37% have nothing to do with the rows that
     were there, so the user loses their place either way, and the fraction is costlier to compute (a rank-range
     select).
   - **Budget.** One sequential read of about 9 bytes a row (key lane, group code, filter bit): ≈ 4–5 ms at 1M in
     Bayān, inline, drawn in the click's frame (≤ 16.7 ms); ≈ 25 ms at 10M, run as the first pool job, drawn in the
     second frame (≤ 33 ms). The exception is text whose prefix lane can't decide (most names sharing more than 8 key
     bytes): every row needs an arena compare, one sequential arena read: ≈ 25 ms at 1M and ≈ 0.15 s at 10M. T8d
     measures all three.
2. **Finish on the compute pool.** The full build (R46) runs as a `serveCompute` job right after. It is
   **cancellable by a newer sort**: `GridOrder` keeps a sort generation in an `Arc<Atomic<i64>>` that the job's
   input shares (as `TaskProgress` is shared today, `src/kit/ui/run/task.byn:41-50`); the job reads it once per
   64k rows and per bucket and returns null when it changed, so a newer click waits ≤ ~1 ms for the pool, and the
   `Task`'s `.replace` policy drops a stale result anyway (L032). The job reports its progress (rows placed) through
   `TaskProgress`. A click on the same header to **reverse** while the build runs does not cancel it (the `asc`
   slab serves both directions, R47); only the first screen is recomputed for the new direction.
3. **Results land as one atomic `gridReorder`** (R58): the first screen lands as one provisional reorder, the full
   order as one final reorder. At each landing the anchor, active, editor and top rows are mapped from their
   current model ids (R58), so nothing the user did in between is undone. When the user has not scrolled, the final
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
     selected at once, and the rest reappear at the landing. A click, ⇧-click or ⌘-click on a known row acts at once.
     A range or a key move that ends on a placeholder row is held as view rows and resolved to model ids at the
     landing (the final order is the one the user saw the positions of).
   - **Typing to select** (R15): the prefix is kept and `find` is posted when the order lands (the app needs the
     order to answer it). **Page Down, arrows, Home/End** move by view rows as always, onto placeholders if need be
     (held as above). **Copy and drag** of rows, which need view order, run at the landing.
   - **Accessibility:** the row count stays the same, and placeholder rows are published as rows whose cells read
     "Sorting" (localized). The header's sort direction changes at once. At the landing of an async sort the grid
     posts an announcement, "Sorted by Name" (localized), then the usual selection change notes. A sync sort
     announces nothing: the header change is enough.
5. **Small listings sort synchronously.** At or under `gridSyncSortRows` = 50,000 rows, or when T8b's measured rate
   puts the full build under 6 ms (the frame's sort share, leaving R35's 8 ms for new cells), the full sort runs
   inline in the click's frame, with no provisional view, placeholders or announcement, so there is no flash. A cached
   key is always the R49 fast path. Visible-first applies only to a fresh (or stale) key above the threshold.
6. **Budget (R44, R46).** First screen ≤ 16.7 ms at 1M and ≤ 33 ms at 10M for any column (the shared-prefix text
   exception above); the full order in the background within R44's existing rows. The 180 ms / 2.1 s worst case of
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
