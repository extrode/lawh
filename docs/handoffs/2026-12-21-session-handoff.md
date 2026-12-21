# Session handoff — 2026-12-21

For the next session. Read this, then `docs/lessons/for-ai.md`, then the board
(`~/Developer/ikhbat.org/coordination.md`).

## State

| | Commit | Notes |
|---|---|---|
| `main` | 7edc42f2 | `release: 0.2.0`, tag **v0.2.0**, GitHub pre-release published with src, docs, gallery tarballs |
| `dev` | after this handoff's merge (was 7d4d8f4a, `merge: main after 0.2.0`) | 2771 tests, 36 laws enacted, 19 proposed, all hold |
| main checkout | branch `chore/idle` | clean; `tmp/` is local scratch (`tmp/handoff-next.md` is a running log) |

Bayān pin: v0.5.7 (`B=$(bash scripts/install-bayan.sh)`). No workers running, no live worktrees of mine.

## Owner decisions this session

- 015 (2026-12-20): see the file. Its items 4–7 are carried out.
- **016 (2026-12-21):** L019 amended (grid AX elements belong to L039); plan 012 "Path to 1.0" stands for now, the
  owner may adjust it after a full read.
- Standing permissions: tag, push and publish a Lawh release once checks pass; ghosthive and the Windows box may be
  used unattended, carefully. The owner expects unattended work with a digest at milestones.

## What shipped this session

- **0.2.0 released.** The on-screen look-check caught a double pointer set (AppKit set the arrow and then Lawh's
  hover set it again on leaving the content; came with ff7e600a); fixed in both trees. `ship.sh` stopped at the
  dev merge on a CHANGELOG conflict; resolved by taking main's CHANGELOG and putting the 20 bullets written after
  the cut (diffed against dev 9203d775, the commit the release took in) under `[Unreleased]`; pushed and published by
  hand.
- **On dev since 0.2.0 (for 0.3), all headless-tested:**
  - Grid: ⇧/⌘-press with drags on fixed; `ui.gridInset`, `ui.cellAt`, `ui.cellTextRect`, `ui.anyOverlayOpen`,
    `GridDragZone.decideByDirection(col)`.
  - `ui.setListDrops`, registered chords beat a focused list, `Command` alternates/groups/`all()`, `EventKind.swipe`.
  - `MenuBar.addHelpMenu`, `\,` in scripts, `kp-*` key names, `ui.setRowSkips`, label classes `danger`/`empty`.
  - Label ellipsis: `text-overflow`, `white-space: nowrap`, `ui.setTruncate(.end|.middle|.none|.auto)`,
    `ui.shownText`. `overflow: hidden` now clips at the padding box (changed three goldens, intended).
  - Single-line field scrolls horizontally to its caret (start shown when unfocused; RTL right edge).
  - `process` allowed in compute tasks (`ITaskWork` uses `process`; **breaking** for callers that declare effects).
    Don't use `Io.run(timeout:)` off the UI thread: Bayān's child table has no lock (asked on the board).
  - `gridKeyCells` + `ICells.sortGroup`/`includes` + `GridCollator.open(natural:, caseless:)`; 100k rows ~60 ms.
  - VoiceOver: `AxLines` text attributes for app-drawn text (Midad), `Platform.axActive()`; grid AXTable/AXOutline
    rows, cells, columns, headers, selection, `EventKind.ax` way back. L039 enacted.

## Not verified (needs the screen or a person)

Native code that compiles but never ran: `LawhAxTextElement`, `LawhAxGridElement` and the `ax` event queue (T24
hands-on VoiceOver session), Help menu search field, keypad key codes on a real window, swipe direction, list drop
ring, Share picker / Open With / Services, tag dot colours vs Finder, Window ▸ Fill/Center, typing after full screen,
dimmer gutter number and 42% cut rows in dark mode, real ⌥/⌘ during a drag. Owner's list; do them when the owner is
at the Mac or has left it unlocked for on-screen tests.

Also open from the asks audit (`tmp/asks-audit.md`, local): unconfirmed #18 (overlay deaf after remove), #39
(Midad's redundant clear), Dalil DT 72 (Return in a list; probably fixed by "chords beat a focused list"). Verify
before telling Dalil/Midad.

## Next (0.3, plan `docs/plans/2026-12-20-012-path-to-1-0.md`)

In this order unless the owner or Dalil reorders:

1. Styled label runs (spans in labels and cells) and an app stylesheet call.
2. Group headers and icon view in the grid (Dalil order item 4).
3. Multi-row edit; unified title bar / `setMaterial`.
4. Midad: IME caret rect (the field-scroll IME gap too), driver gaps, CoreText advances.
5. Small leftovers: `text-decoration: line-through`; field autoscroll while the pointer is held past the edge;
   AxNote for AXSelectedCellsChanged/AXRowCountChanged; AXSelectedRows set by VoiceOver; AXColumn AXIndex and cells;
   `natural`/`caseless` collation on Linux/Windows; skipped rows announced as headings.
6. After 0.3: L1 API (0.4), settle D4 units first, then the D1 proof gate (decision 015).

Keep reading the board for new Dalil/Midad asks and meet them first if they block.

## How I worked (keep doing it)

- Workers (`lead`) in a worktree off dev: `git worktree add -q -b <branch> /tmp/lawh-x dev`, brief them fully,
  headless only, 45-min limit, gates start by minute 35; they usually time out, so resume with a 30–35-min
  "finish" task. They commit on `worker/<id>`, which merges into the branch automatically.
- Merge: `git worktree add -q -b merge/<x> /tmp/lawh-m dev`, `git merge --no-ff <branch>`, CHANGELOG/lessons/todo
  conflicts with the keep-both regex, then gates **serially**: `$B test`, `check-goldens.sh`, `l10n-check.sh`,
  `check-look.sh`, `check-style.sh` (if style touched), `build-check.sh`, `laws-check.js --run`. Then
  `git fetch -q . merge/<x>:dev && git push -q origin dev`, remove the worktree and branch, post a board line.
- On-screen runs: `bash scripts/with-screen.sh [--watching] <cmd>`; `look-check`, `driver-resize`, `parity-check`
  are invalid with `--watching`. Lock check:
  `python3 -c "import Quartz;print(Quartz.CGSessionCopyCurrentDictionary().get('CGSSessionScreenIsLocked'))"`.
- Release: `scripts/release/ship.sh X.Y.Z --execute` from the main checkout on `release/X.Y.Z`. If it stops at the
  dev merge, resolve on a `merge/` branch (the pre-commit hook refuses commits on dev), then run the remaining
  steps (push main, dev, tag; `gh release create`) by hand.
