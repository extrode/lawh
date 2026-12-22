# Current Task: V3 sticky/group-aware layouts

**Task:** Implement exact sticky table headers and group-aware icon-row layout after owner approval.

**Status:** UNBLOCKED 2026-12-22 — both owner decisions approved (see plan, "Owner decisions"); implementation dispatched to Sol.

**From:** work/tasklist.md V3 and `docs/plans/2026-12-21-014-v3-sticky-group-layout.md`

## Required owner decisions
1. ~~Approve the public `ICells.groupHeaderCount`/`groupHeaderRow` API plus `GridOrder` boundary getters, preserving legacy `rowKind` behavior when no index is supplied.~~ — **approved 2026-12-22; push-up only, plus a per-grid on/off switch (default on).**
2. ~~Approve, constrain or defer the O(G) grouped-icon rebuild~~ — **approved by owner 2026-12-22: O(G), unbounded G.**

## Why blocked
Neon proved that `rowKind` alone cannot provide exact sticky/grouped virtual geometry without O(N) scans or estimates. Capped backward scans can miss headers; capped indexes and estimated visual rows break hit-testing, reveal, AX and scrolled-equals-fresh geometry.

## Coordination
Both asks remain open on `~/Developer/ikhbat.org/coordination.md` (`lawh → owner, dalil`, 2026-12-21), re-checked after V2b. Sol implements only after both decisions are recorded; Neon owns design review and final code review. Do not implement around this blocker.

V2b headless image rasterisation is complete; see `work/status/previous.md`.
