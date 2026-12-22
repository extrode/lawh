# Current Task: V3 sticky/group-aware layouts

**Task:** Implement exact sticky table headers and group-aware icon-row layout after owner approval.

**Status:** UNBLOCKED 2026-12-22 — both owner decisions approved (see plan, "Owner decisions"); Sol (`lead-gpt-qj49`) started before the 3-style revision and builds push-up + on/off; a Claude worker then turns the switch into the 3-style setting. Owner 2026-12-22: use Claude workers (Opus) from now on, Sol/others later.

**From:** work/tasklist.md V3 and `docs/plans/2026-12-21-014-v3-sticky-group-layout.md`

## Required owner decisions
1. ~~Approve the public `ICells.groupHeaderCount`/`groupHeaderRow` API plus `GridOrder` boundary getters, preserving legacy `rowKind` behavior when no index is supplied.~~ — **approved 2026-12-22; per-grid style push-up (default) / swap / off (owner, revised same day).**
2. ~~Approve, constrain or defer the O(G) grouped-icon rebuild~~ — **approved by owner 2026-12-22: O(G), unbounded G.**

## Why blocked
Neon proved that `rowKind` alone cannot provide exact sticky/grouped virtual geometry without O(N) scans or estimates. Capped backward scans can miss headers; capped indexes and estimated visual rows break hit-testing, reveal, AX and scrolled-equals-fresh geometry.

## Coordination
Both asks remain open on `~/Developer/ikhbat.org/coordination.md` (`lawh → owner, dalil`, 2026-12-21), re-checked after V2b. Sol implements only after both decisions are recorded; Neon owns design review and final code review. Do not implement around this blocker.

V2b headless image rasterisation is complete; see `work/status/previous.md`.

## Progress 2026-12-22
- Sol landed push-up + on/off, boundary API and grouped icons: `012e6803`, merge `bf9676c2`. Main re-ran the full suite: 2,821 passed. Sol's claimed "Neon review" was not a real one (workers have no Neon).
- Real Neon review: 1 high (pinned header unclipped during push-up), test gaps (frozen rows, icon drop ring/scroll, AX show, 256+ headers), 2 low. Sol's commit reverted owner docs, but the merge restored them (HEAD is correct).
- Opus `lead-api-6uly` ($8 cap): 3-style enum (pushUp default / swap / off) + all Neon findings. Then a Neon re-review, laws, and a tick.
- Parallel: Opus `lead-api-tt36` ($5 cap) is rewriting `docs/lessons/for-ai.md` per the owner's A–E decisions.
