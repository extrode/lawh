# Next Task: V3 sticky/group-aware layouts — blocked

**Task:** Implement exact sticky table headers and group-aware icon-row layout after owner approval.

**Blocker:** Neon proved that `rowKind` alone cannot provide exact sticky/grouped virtual geometry without O(N) scans or estimates. Two decisions are open on `~/Developer/ikhbat.org/coordination.md` (`lawh → owner, dalil`, 2026-12-21):
1. Approve the public `ICells.groupHeaderCount`/`groupHeaderRow` and `GridOrder` boundary getters, preserving legacy `rowKind` behavior when no index is supplied.
2. Approve, constrain or defer the O(G) exact grouped-icon prefix rebuild on structural/`iconsPerRow` changes for unbounded G.

Read `docs/plans/2026-12-21-014-v3-sticky-group-layout.md` before starting. Sol implements only after both decisions are recorded; Neon reviews design and implementation. Re-check the board for the owner's answer rather than assuming approval.
