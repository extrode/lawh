# Previous

The task that just finished: merged into `dev`, not necessarily released. One task, a few bullets.
`/status roll` moves `current` here, `next` into `current`, and pulls a fresh task from
`../tasklist.md` into `next`. When a release is tagged, the same work is summarised in
`../../CHANGELOG.md`.

- T5 Spec 005 style compiler: approved 2026-12-10 by the owner after Neon's review (relayed by the Bayān session):
  classes and `#id` in the node table, generated `.byn` committed with a freshness check, custom properties at build
  time (run-time token table later), size breakpoints as boolean media conditions, strict everywhere (reverses
  Lawh's recommendation), `px` = DIP × scale, Q7 out of scope. Neon's five amended: custom properties only on
  `:root` (R1a), `::placeholder`/`::selection` sub-groups (R3a), ancestor-step compound match (R17), variant
  sensitivity mask (R15, R18), inheritance list and `overflow` marks layout (R5, R6).
