# Owner digest, 2026-12-18

`dev` = **5d06247**, pushed to origin (extrode/lawh). `release-check`: **19 of 19 gates pass**, on-screen gates
included. 2,176 tests. Nothing was pushed to boomerang.

## What shipped today

| Area | Result |
|---|---|
| v0.1.0 GitHub release | https://github.com/extrode/lawh/releases/tag/v0.1.0: source, runnable macOS gallery, docs, SHA256SUMS |
| Release process | `scripts/release/` (cut, preflight, package, notes, ship), modeled on Bayān's; `docs/releasing.md` |
| Live resize | Content reflows while you drag the corner. 30 frames per drag, median 4 ms each. Gate: `driver-resize` |
| Native leak | Gallery 7,673 → 175 bytes per event; peak 43 → 28 MB. The accessibility tree rebuilt strings on every update |
| Memory and speed gate | `perf-check.sh`: 10 metrics against `testdata/perf/budgets.txt`. It fails the old leaky build |
| Long lines | A line over ~10,000 characters crashed text layout (a CoreText limit). Now laid out in pieces |
| Text torture (spec 008) | UAX #14 line breaking, hyphenation, corpus in 14 scripts, laws L020–L022 |
| Small fixes | Kit strings in Arabic; gallery section gaps; no ticks while idle; no caret blink when scrolled away; glyph culling |
| Public repo | Human README with screenshots, website (30 pages), `CONTRIBUTING.md` (no contributions yet), secrets scan clean |
| Cleanup | Only `main` and `dev` are left, locally and on GitHub. Dropped work is kept as 10 local `archive/*` tags |

## Midad and Dalil

- **Midad**: a bundle is ready in `~/Developer/ikhbat.org/handoff/midad-lawh-2026-12-18/`.
  - **Status bar:** fits narrow windows; the right side shortens and the name gets "…".
  - **Leaks:** 2,271 → 735 bytes per event; typing in a 900 KB file is 3.4 ms faster per key.
  - **Pin move:** Midad needs to move its Lawh pin to get live resize. No code change is needed.
  - **Try it now:** "Midad (latest, live resize)" is the copy running on `/tmp/play-latest.txt`, at 21 MB. TextEdit
    uses 24 MB on the same file, so this is normal for a Mac app.
- **Dalil**: `~/Developer/ikhbat.org/handoff/dalil-lawh-2026-12-18/README.md` says which of its todos Lawh answers and
  that its controls (table first) come in 0.3.0.
- Both handoffs are on the board.

## You need to do

1. **Bayān.** Paste into its session:
   `Read ~/Developer/ikhbat.org/handoff/lawh-leaks-056/README.md and act on its two asks.`
2. **Website.**
   - In GitHub → extrode/lawh → Settings → Pages, set Source to **GitHub Actions**.
   - Add a DNS record: `CNAME lawh → extrode.github.io`.
   - The site deploys from `main`, at the next release or by running the Pages workflow by hand.
   - Once the certificate is issued, tick Enforce HTTPS.
3. **Shell profile.** Add `export LAWH_LINUX_HOST=ghosthive`. The Linux gate needs it now that the host name is out of
   the repo.
4. **Make the repo public** when ready.
   - Commit authors (your name and email, plus Claude and neon) become public with the history.
   - So do `work/`, `docs/handoffs/` and `AGENTS.md`.

## Decisions (the default stands if you say nothing)

| # | Question | Default |
|---|---|---|
| 1 | Commercial-license contact: `LICENSE.md` §2.4 says licensing@ikhbat.org, the README says "from Extrode" | keep ikhbat.org until islamiclicense.org answers the board question |
| 2 | Live resize doesn't yet support Option-drag (resize from center), Shift (keep aspect), snapping or the resize cursor | do them in 0.2.0 (in todo) |
| 3 | The driver's presses in a window's edge zone now resize, as a user's would | keep |
| 4 | Text torture changes: CR LF is one character for Home and End; labels may wrap after a hyphen | keep (correct per Unicode) |
| 5 | Kit translations are compiled into the library; pseudo-locales show only English source text | keep |
| 6 | Perf gate's wall-time ceiling is 54% over baseline (runs vary from 2.2 to 3.4 s) | keep |
| 7 | Midad status bar: when Find doesn't fit, its note goes before the caret; the name keeps at least ⅓ of the width | Midad's call |

## Left for 0.2.0 (about 12-31)

- Pin Bayān 0.5.7 once tagged, and drop the workarounds it makes unnecessary.
- Rename `ui.fail` to `ui.stop`.
- Remaining live-resize polish (decision 2).
- Plan: `docs/plans/2026-12-18-011-release-0-2-0.md`. Open items are in `work/todo.md`.
