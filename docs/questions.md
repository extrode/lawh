# Questions decided without the owner

Choices taken conservatively so work could continue. Each says what was chosen and what changes if the owner
picks otherwise. Newest last.

- 2026-12-10 **Narrowed the same day** (thin host, below). Demo window: a Swift/AppKit host owns the window, keys and glyph drawing; Lawh runs as a child
  process per key and decides run order, levels, grapheme caret stops and caret movement. Reason: Bayān has no
  FFI (0.4.4, 0.5.0 and `dev` stop at `extern c {`); Bayān's `feat/023-ffi` started its parse half today, emission
  later. Otherwise: wait for 023 T4.5 and open the window from Bayān (Lawh milestone 1).
- 2026-12-10 Demo glyphs: CoreText shapes each run Lawh hands it, under a direction override from the run's level,
  so CoreText reorders nothing. Otherwise: Lawh-drawn glyphs need spec 003 (renderer) and shaping, not built.
- 2026-12-10 Arrow keys move the caret visually (macOS default), one grapheme per press. Otherwise: logical
  movement is a second mode in `kit.ui.text` caret stops.
- 2026-12-10 Caret at a direction change: slot `k` takes the edge of its higher-level neighbour (the inner run), so
  every logical boundary has one slot. In the demo the caret right after "Hello " inserts at byte 31 (end of the
  Arabic), the caret left of " world" at byte 6 (start of the Arabic). The first rule (always the left neighbour)
  gave byte 6 twice and made byte 31 unreachable (review 2026-12-10). No split caret is drawn. Otherwise: an
  affinity flag and a split or ticked caret. Consequence (review 2026-12-10): a Latin letter typed at slot 6
  inserts at byte 31 and shows up before " world", away from the caret; only Arabic lands where the caret is.
- 2026-12-10 **Superseded the same day** (thin host, below): process per key, state in argv, instead of a long-lived child: Bayān 0.4.4 has no streaming
  `Io.stdin.readLine(max:)` (0.5.0 only, and it breaks `read(to:)`), and the Bayān pin stays at v0.4.4.
- 2026-12-10 The demo imports the library through a `kit` symlink beside the entry file (0.4.4 has no path
  deps). Otherwise: a package dep once Bayān has one (asked on the coordination board).
- 2026-12-10 Coordination rule: written into Bayān on branch `docs/coordination-rule` but not merged (its `dev` is
  held by `.worktrees/dev-land`); Midad left to the active Midad session. Both asked on the board.
- 2026-12-10 Thin host (user's conditions, same day): Lawh runs as one long-lived child of the Swift host and
  calls it through `kit.platform` over its stdin/stdout (`Io.stdin.read(to:)` blocks and flushes stdout in 0.4.4),
  so `shapeRun` returns glyphs synchronously as it will under FFI. Every exchange starts from Lawh (`next` asks for
  an event), so replies and events never interleave. Numbers cross as decimal text; colors as `rrggbbaa`.
  Otherwise: a binary protocol (faster, not needed at one line per frame).
