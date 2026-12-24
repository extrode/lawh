# Handoff, 2026-12-24 23:00

Nothing of ours is running. All work is committed; nothing below is on `dev` or pushed since `18e953dc`.
Unfinished: the damage bug (1) and spec 020's choices (3).

## Where things are

| Branch | Worktree | State |
|---|---|---|
| `dev` = `origin/dev` | | `18e953dc`: 0.4 steps 0–7 |
| `perf/window-surfaces` | `.worktrees/surf` | **To land.** 0.4 steps 8–9, all reviews, nested splits, caret blink, window surfaces, specs 020–023, the guide, slimmed AGENTS.md. Holds `feat/0.4-steps-8-9` and `integrate/worker-handoff-2026-12-24` |
| `feat/020-controls` | `.worktrees/ctl` | 0.5 begun: spec 020 T1 to T4 and T9, unfinished |
| `integrate/worker-handoff-2026-12-24` | main checkout | `5b7a8d86`, clean, already in `perf/window-surfaces`; another Lawh session made its last commits |

`feat/0.4-steps-8-9` passed the full suite (3225), l10n, goldens, look, alloc, panics, Windows and off-screen ui-check. Its
demo-check failed; the script is corrected on `perf/window-surfaces` and its output there matched, exit code not seen.
**`perf/window-surfaces` itself has not had the full suite.** The guide's samples were changed after their last compile.

Save from `/tmp` (lost on a reboot): `tmp/handoff-tools/` in the main checkout: gate scripts, `bt.sh` (background test),
`dt2.sh` (Dalil's failing test against `surf`; needs `/tmp/dalil-try`, a copy of Dalil `821ddc7` with
`dalil-look-edited.byn` as `src/window/look.byn`), merge helpers, the worker brief.

## Next, in order

1. **Damage bug, narrowed down, not fixed** (`perf/window-surfaces`). Dalil's `recents: Reveal in Finder` breaks L043 at a
   right click. A selected row's fill is inset 10 points (200 to 585 in a band from 190 to 595), but its text may run past
   it. When the selection turns from accent to gray the text turns from white to dark, and only the fill's rect is
   declared as damage (`grid.byn`, `paint`, `GridPaint.damage`), so the text right of 585 keeps its old color. `grid-paint.byn`
   (~:851) already puts a clear prim over the whole strip so that this is covered; find out why it isn't here (perhaps
   the hidden-fill or compare step drops it, `present.byn`, `strips.byn`: not checked). Add a Lawh test: a narrow last column whose text
   crosses the inset, then a change of the grid's focus.
2. **Land 0.4:** `scripts/guide-check.sh --run`; the full suite and headless gates (`g4.sh`), alloc-count, check-panics,
   Windows; ui-check off screen; driver-check **only after asking the owner**. Regenerate `scripts/INDEX.md`. Merge
   `--no-ff` to `dev` through `.worktrees/dev-merge`, push. Then the board: move Midad's (strike, fill) and Dalil's
   (`header-align`, caret) Taken lines to Done with the sha; ask Bayān for BYN2780 (an action holding an `Arc` can't be
   wrapped by a parent). Tick steps 5–9 in `docs/plans/2026-12-20-012-path-to-1-0.md`, release 0.4.
3. **Finish spec 020 T2 to T4, T9** (`feat/020-controls`). Last run: 41 passed, 1 failed, and that run was taken before
   the last commit's spec edit only. The failure: segments keep their full width in a window too narrow
   (`tests/control-choice.test.byn:262`); try `max-inline-size: 100%` on `.segments`. Left: `check-look.sh --goldens`
   for the scenes `segments`, `several`, `radios`, `choice-tabs`, and `toggle` again (`.column > toggle` now starts at the
   edge); view them; one Arabic golden; `Table.setPlace` for "2 of 3"; the picked item gray in a window without focus;
   CHANGELOG; ticks. The native twins compile; `parity-check` hasn't run. Merge `perf/window-surfaces` into it first.
4. Then T5 (accessibility actions), T6 onward in `020-tasks.md`; spec 021 T4 to T10; the guide's `api-notes.md`.

## Rules from the owner, still in force

- Work unattended; questions go in `tmp/questions.md` (§7 to §11 unanswered; the specs' recommended answers hold).
- Few agents: only Sonnet or lower, for easy work. No API workers, no Fable.
- Ask before using his mouse, keyboard, focus or screen. Off-screen runs are fine. Don't kill other sessions' work.
- Don't move any project's Bayān pin to Bayān's `dev` until `fix/move-this-borrowed` lands.
- Asks from Bayān, Midad and Dalil come before roadmap work. Board: use the `board` skill.
- VoiceOver tests 5 and 6 need his ears.
