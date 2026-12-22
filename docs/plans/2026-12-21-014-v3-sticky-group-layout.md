# Plan 014 V3 — sticky headers and group-aware icon layout

Status: **APPROVED by owner 2026-12-22**; implementation underway.
Coordination: `~/Developer/ikhbat.org/coordination.md`, Open, `lawh → owner, dalil`.
Implementation is assigned to Sol (GPT); Neon owns design and correctness review.

## Why the first design was rejected

`ICells.rowKind` can describe a row only when asked. Finding the preceding group for a sticky header therefore needs a backward scan; a cap loses headers in large groups and an uncapped scan is O(N). Likewise, exact grouped-icon geometry needs every preceding group's data count. A 4,096-row exact/estimated split violates scrolled-equals-fresh and produces wrong hit-testing, reveal and AX frames. Neither approach may be implemented.

## Decisions needed before coding

1. **Public boundary API.** Approve default `ICells.groupHeaderCount(grid) => 0` and `groupHeaderRow(grid, at: index) => -1`, plus O(1) `GridOrder.headerCount`/`headerRow` getters. An app owning a `GridOrder` forwards both. When count is 0, all legacy `rowKind == .group` table behavior and flat icon-group skipping remain unchanged; only sticky overlay and exact grouped-icon layout are inactive. When count is positive, rows are strictly increasing, in range, and agree with `rowKind`.
2. **Grouped-icon rebuild cost.** Exact visual prefixes cost O(G) when structure or `iconsPerRow` changes because every group's `ceil(count / perRow)` can change. Approve that cost (Finder/`GridOrder` groups are bounded, at most 256), constrain the supported G, or defer unbounded-G grouped icon layout. There is no exact O(log G) resize alternative for arbitrary G. Sticky table lookup itself is O(log G), with no prefix rebuild.

## Owner decisions (2026-12-22)

1. **Approved:** the boundary API exactly as in item 1 above. The app picks a per-grid pinned-header style, all three from `tmp/v3-options/live.html` (revised by the owner the same day):
   - **push-up** (default; Finder/Mail): the active header stays on top until the next header pushes it out;
   - **swap**: pinned, but switches to the next header the moment it reaches the top, no push;
   - **off**: headers scroll away as today (`NSTableView.floatsGroupRows = NO`); the boundary API still drives grouped icons.
2. **Approved:** O(G) exact grouped-icon prefix rebuild on structural/`iconsPerRow` changes, unbounded G. No cap, no flat fallback.

Mockups the owner reviewed: `tmp/v3-options/index.html`, `tmp/v3-options/live.html` (git-ignored).

## Implementation

1. Add the boundary API and validated structural cache/invalidation (`gridReset`, row/count changes, column-0 `cellsChanged`/`cellsIn`, mode/icon geometry changes). Never query boundaries on a still frame or pure scroll.
2. Sticky table headers: binary-search the active/next header; keep its text/run outside the ordinary ring; paint last with push-up and band clipping; explicitly damage pinned rects when row/run/y changes even if the background rect is identical. Pointer, hover, context and drag hits resolve to the sticky header, never the occluded data row. Cover frozen columns and RTL without duplicate text.
3. Grouped icons: build exact segment/visual-row prefixes only under the approved cost contract. Give each header a full-width visual row and pack only that group's data items, including empty groups and partial rows. Use the same binary-search mapping for windowing, paint, hit-testing, reveal, row rects, keyboard/page movement, rubber band, copy and AX.
4. Preserve legacy fixtures with no boundary API. Add grouped fixtures for painting, empty/partial groups, LTR/RTL, same-rect damage, sticky push-up/hit/AX, navigation/copy/selection and large-N request counts. Refresh gallery and embedded goldens only after output is reviewed.
5. Run focused tests, the full Bayān suite, l10n-check, generated-golden checks, `git diff --check`, structure audit and all laws. Neon reviews the complete diff before the implementation is merged into the feature branch.

## Verification evidence

- V2 landed at `4801de1c`: 2,801 tests, l10n-check, full laws and final Neon review pass.
- V2b landed at `700144c5` (main merge `c28c8af8`): 2,811 tests, l10n-check, full laws and final Neon review pass. It did not change V3 geometry or its blocker.
- Neon's first V3 proposal and its rejection are summarized in `docs/handoffs/2026-12-21-014-neon-connections.md`.
- No V3 source changes have been made while the two owner decisions are open.