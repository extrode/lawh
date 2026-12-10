# Previous

The task that just finished: merged into `dev`, not necessarily released. One task, a few bullets.
`/status roll` moves `current` here, `next` into `current`, and pulls a fresh task from
`../tasklist.md` into `next`. When a release is tagged, the same work is summarised in
`../../CHANGELOG.md`.

- T4 Spec 004 layout: approved 2026-12-10 by the owner after Neon's review (relayed by the Bayān session): f64 snapped
  at output (i64 26.6 fallback), percentages of indefinite = auto, sticky to the scrolling spec, `order` kept, measure
  cache key (inline, block, mode) with 2–4 slots, injected `Owned<dyn I>` measurer. Neon's five problems amended:
  parent-relative offsets (R13, R14, R16), hit-testing with clips, scroll offsets and paint order (R18), paragraph
  handles (R2), absolute descendants (R5, R11a), one snapping rule shared with 003 (R16a).
