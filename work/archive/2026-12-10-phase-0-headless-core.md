# Tasklist — Lawh

Every task for the body of work currently underway. This file **stays put** while work moves
through it: the `status/` rotation is a three-deep sliding window over this list, not a copy of
it.

The unit is one body of work, not one task and not the whole project. "Migrate the storage layer"
is a tasklist. When that work is done the file is emptied and refilled for the next body of work,
and what shipped is summarised in `CHANGELOG.md`.

## How it feeds the rotation

```
tasklist.md        T1 [x]  T2 [x]  T3 [x]  T4 [x]  T5 [ ]  T6 [ ]  T7 [ ]
                            |       |       |
                            v       v       v
status/          previous.md  current.md  next.md      <- one task each
```

On each task completion, in this order:
1. `current.md` -> `previous.md`
2. `next.md` -> `current.md`
3. the next unchecked task here -> `next.md`, and tick it off here when it lands

`/status roll` does exactly this. `tasklist.md` is not touched by the rotation except for the
tick.

## Relationship to the neighbours

- `todo.md` is the *unscheduled* backlog: things worth doing that nobody has committed to. A task
  arrives here from there, or from a spec, or from the user directly.
- For Durable-tier work this list is `docs/specs/<NNN>-*/<NNN>-tasks.md`. Point at it rather than
  duplicating it — two copies of a task list is one stale copy.
- `milestones.md` is where the project is going. A tasklist is how one milestone gets done.

## Today (2026-12-10): macOS BiDi caret demo — ranks above everything below

Goal: a macOS window shows one line mixing Arabic and English in correct BiDi order, and the
arrow keys move the caret across the direction change. Output: a screenshot and one command.

Shape (workaround, because Bayān has no FFI): a Swift/AppKit host owns the window, the keys and
glyph drawing. For every key it runs the Lawh demo program, which uses `kit.ui.text` to decide run
order, levels, grapheme caret stops and where the caret goes. Lawh decides the order; CoreText only
shapes and draws each run Lawh hands it.

Protocol (fixed here so D1/D2 and D3 can be built apart): `demo/bidi-caret/main.byn`, run as
`bayan run demo/bidi-caret/main.byn -- --slot <k> --key <left|right|home|end|none>`, prints UTF-8
lines: `text <line>`, `base <0|1>`, then `run <start> <until> <level>` per run in visual order,
`cluster <start> <until>` per grapheme in visual order (byte offsets), and last
`caret <slot> <byte>`: slot = clusters left of the caret (0..n), byte = logical insertion offset.

- [x] D1 `kit.ui.text` caret stops: grapheme clusters of a `BidiLine` in visual order, slot → logical
  insertion byte, visual left/right/home/end — done when: `tests/caret.test.byn` passes for LTR-only,
  RTL-only, mixed LTR base, mixed RTL base, and the two slots at each direction change
- [x] D2 Demo program `demo/bidi-caret/main.byn` speaking the protocol above, importing the library
  through a `kit` symlink beside it — done when: `scripts/demo-check.sh` compares its output for a
  fixed key sequence with `testdata/demo/*.txt` and passes
- [x] D3 macOS host `demo/bidi-caret/macos/main.swift`: NSWindow, draws runs left to right in Lawh's
  order with CoreText, draws the caret at the slot's x, arrow keys/Home/End rerun D2 — done when: it
  builds with `swiftc` and shows the line with a stub frame file before D2 exists
- [x] D4 One command `scripts/demo-macos.sh`: builds D2 and D3 and opens the window;
  `--snapshot <png> --keys <seq>` renders off-screen to a PNG for review — done when: a fresh
  `dev` checkout plus that one command opens the window
- [x] D5 Screenshot after moving the caret across the Arabic/English boundary, sent to the user —
  done when: sent, with the command

Dependencies:

| On | What | Blocks the demo? | Today |
|---|---|---|---|
| Bayān | FFI: `extern c` (spec §18) — not parsed by 0.4.4, 0.5.0 or `dev` (BYN1001 at `extern c {`). Bayān owns it: spec 023 #17, `feat/023-ffi`, local worker `ffi-023` started 2026-12-10 07:28 on gap list + T4.1–T4.2 (parse); emission T4.5 later. Lawh's needs are on the coordination board | Yes, for a window opened from Bayān | Swift host shim owns the window; Lawh runs as a child process per key. Lawh builds no FFI |
| Bayān | Path or local package deps (0.4.4 has none) | Yes, a demo package cannot import `local/lawh` | `kit` symlink beside the entry file (BYN2004 help says modules resolve next to the entry) |
| Bayān | Streaming `Io.stdin.readLine(max:)` (0.5.0 only, breaking `read(to:)`) | No | Process per key, state in argv |
| Bayān | Shaping, fonts, rasterizer (spec 003 not built) | Yes, for Lawh-drawn glyphs | CoreText shapes and draws each run |
| Bayān pin | v0.5.1 (`scripts/install-bayan.sh`), moved 2026-12-10 | No | `stdin.read` migrated to the `Untrusted` form; FFI and path deps are still absent in 0.5.1 |
| Midad | Nothing; Midad is downstream of Lawh | No | — |

## Current work: phase 0 specs (headless core)

- [x] T1 Spec 001 node table: stable ids, roles, names, state flags as pseudo-classes, dirty bits with descendant propagation — done when: spec approved
- [x] T2 Spec 002 text layer `kit.ui.text`: UAX #9 BiDi, UAX #29 graphemes, width; imports only core/std (decision 001) — done when: spec approved, acceptance = Unicode conformance files pass in full
- [x] T3 Spec 003 renderer: display list per node, damage in the back-end contract, software rasterizer, golden-image harness — done when: spec approved (draft written: `docs/specs/003-renderer/003-spec.md`)
- [x] T4 Spec 004 layout: flex subset, measure/arrange, logical→physical per node — done when: spec approved (draft written: `docs/specs/004-layout/004-spec.md`)
- [x] T5 Spec 005 style compiler: CSS subset, selectors, build-time cascade into typed groups, rejects unknown — done when: spec approved (draft written: `docs/specs/005-style-compiler/005-spec.md`)
- [x] T6 Build spec 003 renderer (`docs/specs/003-renderer/003-tasks.md`) — done when: every task there is ticked; T1–T11 merged 2026-12-10, T12–T23 done 2026-12-10 (L001–L006 enacted and proven)
- [x] T7 Build spec 004 layout (`docs/specs/004-layout/004-tasks.md`) — done when: T1–T14 merged; T15–T22 wait for law enactment
- [x] T8 Build spec 005 style compiler (`docs/specs/005-style-compiler/`) — done when: plan and tasks written, every
  task ticked; T1–T15 merged 2026-12-10, T16–T21 done 2026-12-10 (L011–L013 enacted and proven)
