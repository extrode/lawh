# Midad 024 menu keys — working handoff

Date: 2026-12-22

## Branches and jobs

- Parent: `fix/native-menu-key-equivalents` in `tmp/menu-key-equivalents`, HEAD `84a35e4a`.
- Sol integration: `sol/menu-keys-integration` in `tmp/sol-menu-keys`, based at plan commit `1bb8873f`.
- Sol job: `builder-gpt-qbi6`; child worktree `/Users/sy/.pi/workers/worktrees/sol-menu-keys-builder-gpt-qbi6`.
- Main Lawh checkout remains on `feat/grid-group-headers-icon-view` at `91bfda1d`; plan 014 V3 is untouched and still
  blocked on both owner decisions on the coordination board.

## Verified so far

- Parent baseline: 2,782 tests passed.
- Sol first pass: 72 focused tests and 2,789 full-suite tests passed; demo build exited 0; l10n-check passed;
  `git diff --check` passed; structure audit reported 0 errors and 113 known warnings.
- Sol's first laws command hit the 360-second tool timeout, not a verdict. It restarted the standard
  `deno run -A ~/.claude/tools/laws-check.js --run` in the background. Main must rerun the final laws gate after the
  last code change regardless.
- `with-screen.sh --watching` still exits 4 (`screen asleep or locked`). No driven ui-check, native golden, or native
  perf/leak pass may be claimed. Sol inspected a snapshot-only demo PNG; that is not driven verification.

## Required follow-up

Neon's early code review found one medium issue: `Native.shiftCharacter` returns string slices and all three mapping
helpers use `uses alloc`. Bayān does not free those built strings, so this can leak on every shifted key event. Sol
must replace the slices with literal-returning tables and remove `uses alloc` from the helpers/shared implementation.
The parent plan at `84a35e4a` now states this requirement. Neon found no other high/medium issue in the first diff.

After Sol's current run settles, resume `builder-gpt-qbi6` for that fix and rerun focused/full tests. Then:

1. Neon reviews the final diff.
2. Main merges the Sol integration branch into the parent only after review, then independently runs focused/full
   tests, l10n-check, diff-check, structure audit and the standard full laws command.
3. When the screen is unlocked, run `scripts/ui-check-macos.sh --write` and `scripts/perf-check.sh --native` through
   `scripts/with-screen.sh --watching`. Generate `testdata/golden/native/menu-key-equivalents.png` only from an
   agreeing driven/snapshot run and inspect it.
4. Tick M1 and rotate `work/status`; update the plan, this handoff and the coordination board with exact results.
