# Lawh — agent instructions

This is the instruction file. `CLAUDE.md` beside it is a one-line `@AGENTS.md` shim, because
Claude Code injects `CLAUDE.md` into context at load and does **not** inject `AGENTS.md`
(verified empirically on 2.1.220, both directions). Other agent tools read `AGENTS.md` directly.
Edit this file; never edit the shim.

## Where things live

**Do not search the repo to find these. This table is the map — read it and go straight there.**

| Path | Holds | Lifetime |
|---|---|---|
| `README.md` | What this project is, how to run it, how to build it | Repo |
| `AGENTS.md` | This file. Rules an agent must follow here | Repo |
| `CHANGELOG.md` | What shipped, written at release, not per commit | Repo |
| `CONTRIBUTING.md` | For outside readers: contributions not accepted yet, how to report issues, how to build | Repo |
| `docs/assets/screens/` | README screenshots, from the off-screen `--snapshot` path | Repo |
| `site/` | The website (lawh.extrode.com): pages, theme, CNAME. Built by `scripts/site-build.sh` into `dist/site/` | Repo |
| `.pi/skills/` | Project skills, loaded on demand (`board`: the coordination board) | Repo |
| `.github/workflows/pages.yml` | Builds `site/` and deploys it to GitHub Pages on pushes to `main` | Repo |
| `work/tasklist.md` | **Every task for the body of work underway.** Start here | Body of work |
| `work/status/current.md` | The one task being worked on right now | One task |
| `work/status/next.md` | The one task to start next, pulled from the tasklist | One task |
| `work/status/previous.md` | The task that just finished | One task |
| `work/todo.md` | Unscheduled backlog. Out-of-scope findings land here | Repo |
| `work/milestones.md` | Where the project is going. Coarse, rarely edited | Repo |
| `examples/` | Small apps comparing app-API designs (doc 019), built as outside apps through a path dependency | Repo |
| `budget/` | Perf baselines written by `scripts/budget-macos.sh` | Repo |
| `native-twins/` | Native twins of the gallery per OS (AppKit, SwiftUI; GTK 4, WinUI later) for `scripts/parity-check-<os>.sh`, spec 016 | Repo |
| `work/archive/` | Completed tasklists, `YYYY-MM-DD-<slug>.md`, one per shipped body of work | Repo |
| `docs/specs/<NNN>-<slug>/` | `<NNN>-{spec,plan,tasks}.md` for durable work | Per spec |
| `docs/plans/2026-12-09-<NNN>-<slug>.md` | Approved plans with no spec | Per plan |
| `docs/architecture/<NNN>-<slug>.md` | Design and architecture notes | Repo |
| `tests/<area>-<topic>.test.byn` | Public-API and law tests, flat (only top-level files compile); naming in `docs/conventions.md` "Test layout" | Repo |
| `src/<module>/<file>.test.byn` | Tests that need the module's private names | Repo |
| `src/kit/ui/testkit/` | Fakes, harnesses, fuzz and datasets that Lawh's and apps' tests reuse (`tests/` is invisible to apps) | Repo |
| `testdata/<area>/` | Test inputs and text goldens; picture goldens in `testdata/golden/<suite>/` (still `testdata/golden/` until decision 008's moves) | Repo |
| `docs/decisions/2026-12-09-<NNN>-<slug>.md` | Decision records, superseded not edited | Repo |
| `docs/laws/<NNN>-<slug>.md` | Rules that must never break, each proven by a tagged test. Human owns the claim, `/prove` owns the proof | Repo |
| `docs/constitution.md` | Binding rules for this project | Repo |
| `docs/conventions.md` | Naming, git flow, cleanup interface | Repo |
| `docs/lessons/for-ai.md` | **Read first. Append when you learn a gotcha** | Repo |
| `docs/lessons/for-humans.md` | Same, for people | Repo |
| `docs/samples/` | Large local data files for benchmarks (git-ignored; README lists them) | Repo |
| `benchmarks/` | Every bench and comparison run's numbers (`runs/*.jsonl`) and reports. Append-only | Repo |
| `scripts/cleanup/<work>.ps1` \| `.sh` | Cleanup scripts, written for the user to run, never run | Per work |

Any subdirectory whose purpose is not obvious from its name has its own `README.md`. If you are
about to guess what a directory is for, read that file instead.

## Starting work

1. Read `work/status/current.md`. That is the task. If it is empty, read `work/tasklist.md`.
2. Read `docs/lessons/for-ai.md` before touching anything — it is where the last session put
   what it wished it had known.
3. Branch off `dev`. Never commit to `dev` or `main`.

## Finishing a task

Every one of these, in the same branch as the work, before the merge:

1. Tick the task in `work/tasklist.md`.
2. Roll the window: `current.md` -> `previous.md`, `next.md` -> `current.md`, next unchecked
   tasklist entry -> `next.md`. `/status roll` does this.
3. Anything found and not fixed goes to `work/todo.md` as one line. Not a fix, not a silence.
4. Anything learned the hard way goes to `docs/lessons/for-ai.md`.
5. Check the files are still where this table says they are, and named the way it says:

   ```
   deno run -A ~/.claude/tools/structure-audit.js
   ```

   Dry run by default; it exits 0 only when the repo is clean. `--execute` applies the moves with
   exactly one correct destination and prints the rest. A home for everything is half of it;
   putting things back is the other half, and this is the half that gets skipped.

6. If `docs/laws/` exists, every enacted law still holds:

   ```
   deno run -A ~/.claude/tools/laws-check.js --run
   ```

   It prints `All laws hold.` or names the law that is open or failing. An open law is not
   merged around; it is proven with `/prove` or the change that broke it is undone.

7. Generated files are fresh and catalogs are valid (`docs/conventions.md`, "Generated-file checks"):

   ```
   bash scripts/l10n-check.sh
   ```

When the whole tasklist is done: summarise it into `CHANGELOG.md` under `## [Unreleased]`, move
`work/tasklist.md` to `work/archive/YYYY-MM-DD-<slug>.md`, and start a fresh one.

## Flow

- **Quick** — one file, nothing to design: branch, edit, test, merge. The commit is the artifact.
- **Standard** — multi-file or a design call: plan mode -> approve -> `/implement --plan <file>`
  -> `/verify` + `/code-review` -> merge. Artifact in `docs/plans/`.
- **Durable** — someone reads it later: `/spec` -> plan mode -> `/plan` -> `/tasks` ->
  `/implement`. Artifact in `docs/specs/<NNN>-<slug>/`.

## Coordination with Bayān and Midad

- Dependency direction: bayan → lawh → midad. A repo never edits another repo's files.
- Shared board: `~/Developer/ikhbat.org/coordination.md`. Don't read it at session start and never read it whole:
  load it on demand (after a merge, before an ask or pin move, when blocked) with the `board` skill
  (`.pi/skills/board/SKILL.md`), which lists only Lawh's lines.
- Lawh builds against a pinned Bayān: **tag `v0.5.8`** (`scripts/install-bayan.sh`). Moving the pin is a deliberate
  commit, made after that version's own tests pass.

## Owner preferences

- **Delegation.** Delegate to Claude workers (Opus `lead`, `builder`; the `-api` variants when the subscription runs
  low) until told otherwise, not Sol/GPT or others. Never kill running work.
- **The screen is his.** Screen runs take the owner's mouse and keyboard: ask before any GUI or benchmark session,
  keep it short, release it after (kill `caffeinate`), and record contested input in `benchmarks/README.md`.
- **Off-screen by default.** While the owner is at the machine, checks that need a screen run off the visible area
  (`with-screen.sh --watching`). Demos he asked to watch run on-screen, after asking.
- **Show, don't name.** When he should look at something, open it in the foreground (`open -a Firefox <file>`) from a
  path that exists in his checkout (a file merged to `dev` is missing while his tree is on another branch), or a
  copy in `/tmp`.
- **Releases.** Tag, push and publish a Lawh release once its checks pass, without asking.
- **Other machines.** ghosthive (Linux) and the Windows box may be used unattended, carefully: no installs or settings
  changes beyond the task, close what you open, write down what you touched.

## Rules

- **Compare against the best.** Every comparison (parity, benchmarks, research) is against the best product in its
  class, per metric, never the average. The goal is to beat the best.
- **Fair rivals.** A rival's app, twin or bench harness is written as well as its own experts would: release builds,
  its recommended fast paths and settings, extensions off, the same warm or cold state as ours. Record the settings
  with the numbers. A comparison that flatters us is a bug.
- **Same features before a comparison.** Don't bench against rivals until ours has the features being compared
  (highlighting, completion, LSP, …). Until then a number is a theory. Internal budgets and headless micro-benches
  of our own code are fine.
- **Keep every number.** Each bench or comparison run appends its results to `benchmarks/` (see its README), so runs
  can be compared over time: to see how much we improved, and whether a test was biased.
- **Numbers inform, people decide.** Benchmarks don't replace a developer at the machine. Every comparison ends with a
  hands-on session, and its notes go in the report.

- Cleanup is never performed, only written: `scripts/cleanup/<work>.ps1` (or `.sh`) for the user
  to run. Dry run is the default; `--execute` / `-e` is the only way to act.
- New files and directories are `kebab-case`, except names someone else's tooling reads.
- Touch only what the task requires.
- Writing (docs, README, board, handoffs): brevity with clarity. Fewest words that keep the meaning; human voice.
- Git remotes: `origin` (github.com/extrode/lawh, public) is the home: push `main`, `dev` and tags there.
  Never push to `boomerang` (boomerang-org/lawh) unless the owner asks or the session runs in Claude Code cloud.
