# Current Task: Design and implement sticky/group-aware grid layouts

**Task:** V3 — sticky table group headers and exact group-aware icon-row layout, including input, copy, AX and tests

**From:** work/tasklist.md V3 and plan 014

**Started:** 2026-12-21, after V2 completed

## Dependencies
- V2 is complete: 2,801 tests, l10n-check, full laws and final Neon review pass.
- Neon designed V3 and rejected the first proposal's capped backward scans and estimated geometry above 4,096 rows. Those approaches violate viewport-bounded work and scrolled-equals-fresh.

## Design direction
1. Add the smallest explicit app-supplied group-boundary API/index; do not reconstruct boundaries with an O(N) or capped `rowKind` scan.
2. Cache validated, strictly increasing header rows only on structural invalidation. Use binary search and exact visual-row prefixes for sticky lookup and icon geometry.
3. Keep a pinned sticky run outside the ordinary ring; paint it last, damage same-rect text/row changes, and make pointer hits resolve to the header rather than the occluded data row.
4. Give each icon group a full-width header visual row and pack only its own data items. Route hit-testing, reveal, row rects, navigation, rubber band and AX through the same exact mapping.
5. Preserve L034/L035/L036/L037/L038/L039/L040/L043 with large-group and large-row-count tests, RTL, damage, empty groups and still-frame request counts.

## Delivery
- Neon owns design review and final correctness review.
- Sol (GPT) owns implementation and focused tests; the main session owns merges, full gates, status and coordination.
- Write the detailed V3 plan/tests before geometry changes. Do not fold unrelated grid work into V3.

## Separate follow-up
Headless `UiFrame.raster` image support remains in `work/todo.md`; it is not part of V3.
