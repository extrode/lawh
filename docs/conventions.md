# Conventions — Lawh

Mechanical how-we-work rules. Defaults are inherited from ~/.claude/templates/project-rules.md;
this file records project-specific deltas. Binding principles live in docs/constitution.md;
project memory lives in docs/lessons/.

## File & directory naming
- kebab-case for files and dirs: `mail-pipeline.md`, `data-model.sql`.
- Except where an established convention dictates otherwise: `README.md`, `CHANGELOG.md`,
  `LICENSE.md`, `Directory.Build.props`, or language-mandated casing (C# `PascalCase.cs`).
- Unsure? Match the nearest existing sibling file.

## Git workflow
- `main` is release-only; `dev` is integration. Never commit directly to either.
- All work on named branches off `dev` (`feat/ fix/ chore/ docs/ refactor/ test/`). Commit often.
- Merge completed branches back to `dev` with `--no-ff`. Always merge once a branch is complete —
  never leave finished work unmerged.
- Release: `dev` -> `main` `--no-ff` + semver tag. No AI attribution. Ask before deleting branches.

## Cleanup policy
- NEVER auto-delete files, branches, or artifacts (the guards block it anyway).
- Instead: append every cleanup candidate to a running list, then generate a reviewed PowerShell
  script at `scripts/cleanup/cleanup-<milestone>.ps1` for the user to run manually.
- **Fixed interface, every script, both shells.** Dry run is what a bare invocation does — there
  is no flag to request one. `--execute` / `-e` is the only way to act; not `-Apply`, `-Force`,
  `--yes` or `-WhatIf`. Anything irreversible beyond that (deleting untracked files, `git rm`,
  dropping tables, rewriting history) needs a second flag named for what it does, on top of
  `--execute`. A dry run always exits 0; `--execute` with a failed precondition exits non-zero.
  `-d`, `-n`, `--delete` and `--dry-run` are refused with exit 2 and a one-line pointer: `-d` means "dry run" in
  some tools and "delete" in others, so guessing either way is unsafe, and a bare run already is the dry run.
- Script rules: `$ErrorActionPreference='Stop'` (or `set -euo pipefail`); safety gate (refuse if
  not on the expected branch); numbered sections; `git branch -d` (never `-D`); print the
  remaining state at the end; header comment naming the work and date that produced it.

## Docs layout
Specs, plans, designs and architecture notes live under `docs/`, committed, never in a
dot-directory and never untracked — they exist to be reviewed in a diff.

```
docs/
  specs/001-a-new-way-for-the-api/          # one dir per spec
    001-spec.md  001-plan.md  001-tasks.md
  plans/2026-07-28-001-workflow-routing.md  # plan-mode work with no spec
  architecture/001-storage-model.md
```

- Numbered always, zero-padded to three, next number allocated by scanning the directory.
- Dated as well where entries accumulate rather than being revised (`plans/`, `decisions/`);
  not in `specs/`, where a spec is updated in place. Date first, `YYYY-MM-DD`, so it sorts.
- An approved plan-mode plan is promoted out of its generated scratch name into `docs/plans/`
  and committed with the branch's first commit.

## Project visibility

`work/` holds the files that answer "what is going on here" without reading the code.
They are updated as part of the work, in the same branch, not batched to the end of a session.

```
CHANGELOG.md            # what shipped. At the ROOT, and written at release, not per commit.
work/
  tasklist.md           # every task for the body of work underway. Stays put.
  milestones.md         # where this is going. Coarse; changes rarely.
  todo.md               # unscheduled backlog. Out-of-scope notes land here.
  status/
    previous.md         # the task that just finished
    current.md          # the ONE task in flight
    next.md             # the ONE task queued
  archive/
    2026-07-28-storage-move.md   # a completed tasklist, one per shipped body of work
```

`tasklist.md` is the task breakdown for the work currently underway. The `status/` trio is a
three-deep sliding window over it, one task each: `current` -> `previous`, `next` -> `current`,
next unchecked tasklist entry -> `next`. The tasklist does not rotate; it is emptied and refilled
when that body of work ships. Durable-tier work already has one at
`docs/specs/<NNN>-*/<NNN>-tasks.md` — point at it rather than keeping a second copy.

An item's path is `todo.md` -> `tasklist.md` -> `status/next.md` -> `status/current.md` ->
`status/previous.md` -> `CHANGELOG.md`.

When `tasklist.md` is fully ticked: summarise it into `CHANGELOG.md` under `## [Unreleased]`, move
it to `work/archive/YYYY-MM-DD-<slug>.md`, and start a fresh one.

`/status` shows the rotation and flags staleness; `/status roll` advances it. `docs/project/` and
`docs/status/` are the pre-2026-07-28 locations — read them if that is what the repo has, but do
not move them without being asked, because the paths are referenced elsewhere.

**Check the layout after every task, not at the end of the body of work.** A file left in the
wrong place for six tasks is a file nobody will move.

## Test layout
Decision 008 (`docs/decisions/2026-12-18-008-test-layout.md`) is the rule; in short:
- `tests/` holds only top-level `<area>-<topic>.test.byn` (Bayān compiles nothing else there). `<area>` is the last
  segment of the module under test (`text-`, `layout-`, `control-`, …); cross-cutting suites are `laws-`, `ui-`,
  `look-`, `torture-`, `budget-`, `golden-`; generated case files end `-cases.test.byn`; Lawh-only helpers go in
  `tests/support-<topic>.test.byn`.
- A test that reads private names sits beside its source (`src/<module>/<file>.test.byn`) and says why on line 1.
- Code apps reuse in their tests or benches (fakes, harnesses, fuzz, datasets) goes in `src/kit/ui/testkit/`, `public`.
- Data in `testdata/<area>/`; picture goldens in `testdata/golden/<suite>/` (`testdata/golden/` until the 008 moves).

## Generated-file checks

Before a merge that touches localization catalogs or `src/kit/locale/`, run `bash scripts/l10n-check.sh`: it fails
a stale generated file (`cldr-gen.byn`, `region-gen.byn`, `words-gen.byn`, `umm-al-qura-gen.byn`, `l10n-gen.byn`) and any catalog error. `tools/l10n/watch.byn` regenerates
`l10n-gen.byn` on save.

## Version

`package.byn`'s `version` is the source: `X.Y.Z-dev` on `dev`, `X.Y.Z` on a release (`scripts/release/cut.sh` strips
`-dev`; it also rewrites the README mirror and the run-time mirror `Lawh.version()` in `src/kit/version/version.byn`,
and `preflight.sh` checks all three). `kit.version`'s `Lawh.version()` and `Lawh.buildId()` are what an app calls to
show Lawh's version beside its own (Midad, Dalil).

The build id is the git short SHA, with `-dirty` on a changed tree. Bayān has no build-time defines, and a SHA is stale
the moment a commit lands, so it cannot be a committed generated file. `src/kit/version/build-gen.byn` is committed as an
unstamped placeholder (`unknown`): a fresh clone and `bayan test` build as they are. `scripts/stamp-build.sh` writes the
SHA into it; `scripts/demo-macos.sh` and `scripts/gallery-macos.sh` stamp, build, and reset it, so the tree stays clean.
A script that builds a demo you will run should do the same. Dev builds (a `-` in the version) put
` — Lawh 0.2.0-dev (abc1234)` on the default window title (not on `--title`), print one `lawh: …` line on stderr at
startup (`LAWH_DEBUG=1` does so on a release too), and every demo takes `--version`. A release shows no suffix.

## Native runs while the owner works

`bash scripts/with-screen.sh --watching <cmd>` runs a native gate without touching the owner's screen: it exports
`LAWH_OFFSCREEN=1` (a demo's `--offscreen` does the same), so every Lawh window opens 20,000 pt right of all screens,
the app never activates, App Nap is held off, and no NSAlert or file panel is shown (an alert answers its first
button, a panel cancels). The busy sheet is a borderless child window there, since `beginSheet:` moves its parent onto
a screen. It refuses a script that posts global input (fling, an axprobe drag, `CGEventPost`, `CGWarpMouse`); a script
whose global input is opt-in names the flag in a `# watching-global: <flag>` line.

Stop a run, its children and caffeinate with `bash scripts/screen-stop.sh` (the job's pid is in
`/tmp/screen-runner.lock/pid`).

| Gate | Valid off-screen | Why |
|---|---|---|
| `ui-check-macos.sh` | yes | events go to the app's own queue; frames come from its bitmap |
| `driver-check-macos.sh` | partly | the ui-check scripts agree, but each run 1 or 2 random rows (of 86 edit rows and the scripts) time out on `receives` with no line from the app; recheck a failed row on-screen |
| `driver-{smoke,accept,button,checkbox,list,locale,look,scroll,split,trace,wake,hang}-macos.sh` | yes | `CGEventPostToPid` keys and clicks reach an inactive, off-screen window; the driver's `receives` check hit-tests AX frames off-screen (`Checks.hitByFrames`) |
| `driver-scope-macos.sh` | yes, but no sheet capture | `screencapture -l` cannot take an off-screen window |
| `driver-latency-macos.sh` | yes | it times event to bitmap, with no display wait |
| `driver-field-macos.sh` | fails on- and off-screen | its script expects 2 changes from one `text:6869` and uses `return`, which is no chord |
| `look-check-macos.sh` | no | the Tab walk needs the app frontmost, and `screencapture -l` fails off-screen |
| `driver-resize-macos.sh`, `parity-check-macos.sh`, `look-check --live-drag` | no (refused) | global pointer input |
| Screen-timed perf (fling, screen recordings, vsync) | no | nothing off-screen reaches the display |

## READMEs

`README.md` at the repo root, always: what this is, how to run it, how to build it, and the
layout table. Someone arriving cold should not have to read code to learn what the project is.

A local `README.md` in any subdirectory whose purpose is not obvious from its name — a few lines
saying what belongs there, what does not, and the naming rule if there is one. The test: if
someone would have to open three files to work out what a directory is for, write one.

Not every directory. `src/` and `tests/` explain themselves; `work/archive/` and
`scripts/cleanup/` do not.

## Instruction file

`AGENTS.md` is the instruction file. `CLAUDE.md` beside it holds the single line `@AGENTS.md`.

Claude Code injects `CLAUDE.md` into context at load and does **not** inject `AGENTS.md` — but it
does honour the `@` import inside `CLAUDE.md`, which pulls the real file in with no tool call.
Verified empirically with a canary in each file, both directions. Every other agent tool reads
`AGENTS.md` directly. So there is one source of truth and a one-line shim nobody edits.

## Specs freshness
- When code diverges from a shipped spec, update `docs/specs/NNN-*/NNN-spec.md` (bump its `Status:`
  and add a `last-verified: 2026-12-09` line). `/spec-status` flags any spec older than its own
  plan/tasks as ⚠ stale.
