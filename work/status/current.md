# Current

What's in flight right now. Keep it SMALL: one focus at a time where possible.

Exactly **one** task, the one being worked on right now. Not a list: the list is `../tasklist.md`,
and this is a window onto one entry of it. If two things are genuinely in flight, that is a fact
worth seeing here rather than hiding, but it is the exception.

- T3 Spec 003 renderer (`docs/specs/003-renderer/003-spec.md`, draft). Waiting: the owner asked Neon for a view on
  Q1–Q8; the Bayān session relays Neon's view and the owner's picks. Meanwhile: work that does not depend on them.

Log (one line every 2 hours, newest last):

- 2026-12-10 07:39 merged to dev: D1–D5 demo (caret stops, demo program, macOS host, `scripts/demo-macos.sh`); 106
  tests, demo-check 42/42; screenshot sent. Blocking the demo: nothing. Open: `docs/stale-facts` (ccc) to collect.
  FFI is Bayān's (`feat/023-ffi`); Lawh waits for its emission run.
- 2026-12-10 08:04 merged to dev: review fix of 43e3f68..3aa24a2 (`fix/review-2026-12-10-1`), `docs/stale-facts`,
  `feat/thin-host` (user's host conditions: `kit.platform` boundary, Lawh lays out and the Swift host only shapes,
  draws and sends events; contract `docs/architecture/001-platform-boundary.md`); 115 tests, demo-check 44 keys.
  Blocking the demo: nothing. Next when bayan posts FFI (1)–(6) on the board: replace the Swift host.
- 2026-12-10 10:00 merged to dev: `feat/host-editing-input` (midad ask: editing keys, `text <hex>` events, program
  args), `fix/host-rtl-space-order` (pen starts at the leftmost glyph; `scripts/host-check.sh`),
  `docs/architecture/002-ffi-extern-declarations.md` (FFI run 2 acceptance, items 7–12 on the board),
  `feat/platform-utf16-map`; 117 tests, demo-check 44 keys. T1–T3 specs await owner approval (relayed by bayan).
- 2026-12-10 specs 001 and 002 marked approved (owner, relayed by the Bayān session); T1, T2 ticked; status rolled
  to T3 (waiting on Q1–Q8 answers) and T4.
