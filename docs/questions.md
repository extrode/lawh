# Questions decided without the owner

Choices taken conservatively so work could continue. Each says what was chosen and what changes if the owner
picks otherwise. Newest last.

- 2026-12-10 Demo window: a Swift/AppKit host owns the window, keys and glyph drawing; Lawh runs as a child
  process per key and decides run order, levels, grapheme caret stops and caret movement. Reason: Bayān has no
  FFI (0.4.4, 0.5.0 and `dev` stop at `extern c {`); Bayān's `feat/023-ffi` started its parse half today, emission
  later. Otherwise: wait for 023 T4.5 and open the window from Bayān (Lawh milestone 1).
- 2026-12-10 Demo glyphs: CoreText shapes each run Lawh hands it, under a direction override from the run's level,
  so CoreText reorders nothing. Otherwise: Lawh-drawn glyphs need spec 003 (renderer) and shaping, not built.
- 2026-12-10 Arrow keys move the caret visually (macOS default), one grapheme per press. Otherwise: logical
  movement is a second mode in `kit.ui.text` caret stops.
- 2026-12-10 Caret at a direction change: slot `k` attaches to the cluster on its left (its right edge gives the
  logical byte), slot 0 to the first cluster's left edge. Two slots on either side of a boundary map to different
  bytes; no split caret is drawn. Otherwise: an affinity flag and a split or ticked caret.
- 2026-12-10 Process per key, state in argv, instead of a long-lived child: Bayān 0.4.4 has no streaming
  `Io.stdin.readLine(max:)` (0.5.0 only, and it breaks `read(to:)`), and the Bayān pin stays at v0.4.4.
- 2026-12-10 The demo imports the library through a `kit` symlink beside the entry file (0.4.4 has no path
  deps). Otherwise: a package dep once Bayān has one (asked on the coordination board).
- 2026-12-10 Coordination rule: written into Bayān on branch `docs/coordination-rule` but not merged (its `dev` is
  held by `.worktrees/dev-land`); Midad left to the active Midad session. Both asked on the board.
