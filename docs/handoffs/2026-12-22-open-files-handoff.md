# Handoff: files opened from Finder, kept file metadata (2026-12-22)

Branch `feat/os-open-files` (off `dev` 496bd404), not merged, not pushed. No workers running from this session.
`dev` 496bd404 is pushed.

## Done
- **M1 off-screen UI check**: `ui-check-macos.sh --write` passed all 26 scripts. The new golden
  `testdata/golden/native/menu-key-equivalents.png` is committed here. `gallery-switch.png` also changed in that
  `--write` run; I restored it without finding out why.
- **Open files** (Midad's ask, blocks its 1.1 command-line handoff): `EventKind.openFiles`, read with
  `PlatformEvent.files`; headless step `open:<path>`. `scripts/open-files-check-macos.sh` passes on a real app bundle:
  launch by a file, two more while running, command-line files once. The `app delegate` and `a quit goes` tests pass.
- Dalil handoff rewritten to stand alone: `~/Developer/ikhbat.org/handoff/lawh-dalil-2026-12-22/README.md`.
- `~/.claude` docs committed there (merge fb7c9a9).

## In progress
- **Open files, one test**: the headless-step test failed because its script used `x`, not a valid step. Changed to
  `text:78`; not rerun. The other `open files` test passed.
- **File metadata** (Midad), in `src/kit/platform/files.byn`, `tests/platform-files.test.byn`:
  `Files.keepMetadata(old, to: made)` before a save's rename, `Files.hidesContents(path)` for files macOS shows as
  empty. The same calls worked in a C trial on APFS and exFAT. Both Bayān tests pass on
  macOS (2 passed); not built for Linux, not reviewed.
- **M1 stays open**: `perf-check.sh --native` fails `native.gallery-leaked-bytes-per-event`, 1592 against 250
  (footprint and wall time pass). The biggest stacks are strings from grid accessibility: `uiGridAccessOne`,
  `uiGridIconAccess` (`grid-access.byn`) and `PlatformAxLines.encode` through `AxPublisher.tableOf` (`ax.byn`). Bayān
  0.5.7 does not free strings (for-ai.md). Not compared with the commit before the menu fix. Report:
  `tmp/perf*/leaks.out`.

## Next
1. Rerun `bayan test --only` for `open files`. Then the full suite, build,
   `l10n-check.sh`, `laws-check.js --run`, a Linux build (`files.byn` has per-OS code), and a review.
2. Merge to `dev`, push, update the board: Midad's 2026-12-21 open-files ask and its metadata need. Tell Midad to
   resolve symlinks before `keepMetadata`.
3. Leak gate: make fewer strings per published frame, or show that it predates M1.
4. Midad's ordered list, `~/Developer/ikhbat.org/handoff/midad-lawh-2026-12-22/README.md`: T15/T16, T13, T12c, T20a,
   T20b. Then `tmp/path-to-1-0.html` towards the next release. Tag `v0.2.0` already exists locally while `dev` is 132
   commits ahead of `main`: check what is released first.

## From the owner (2026-12-22)
- Screen checks approved off-screen. Taking the mouse and keyboard was allowed "for the next hour or so", after telling
  him; that hour is over.
- Pushing `dev` is allowed without asking, "for now".
- When not coordinating with Bayān, Midad or Dalil, work through `tmp/path-to-1-0.html`; do the release, tell him, and
  show what is worth showing.
- AGENTS.md "Owner preferences": he has not read it yet and will say if it needs changes.

## Open questions
- None blocking.
