# Previous

The task that just finished: merged into `dev`, not necessarily released. One task, a few bullets.
`/status roll` moves `current` here, `next` into `current`, and pulls a fresh task from
`../tasklist.md` into `next`. When a release is tagged, the same work is summarised in
`../../CHANGELOG.md`.

- T7 spec 004 layout built on `feat/004-layout` (T1–T14): block and flex layout, incremental passes, positioning,
  paint order, hit testing, `Layout.place`; 243 tests, goldens ok, laws hold (4 enacted, L007–L010 proposed).
  Branch review fixed 10 findings (stale absolute lists on a restyled structural edit, idle paint-order walk, idle
  `place` allocation, slot-keyed scroll offsets, RTL-anchor repaint marks, unclamped flex base, single-line cross
  clamp, `place` doc); 4 left in `work/todo.md` (R6 cache vs nesting needs a spec call).
