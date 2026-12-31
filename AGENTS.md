# Lawh — agent instructions

This is the instruction file. `CLAUDE.md` beside it is a one-line `@AGENTS.md` shim, because
Claude Code injects `CLAUDE.md` into context at load and does **not** inject `AGENTS.md`
(verified empirically on 2.1.220, both directions). Other agent tools read `AGENTS.md` directly.
Edit this file; never edit the shim.

## Where things live

`docs/repo-map.md` lists every path: read it when you don't know where something goes. The usual ones:
`work/status/current.md` (the task), `work/tasklist.md`, `work/todo.md` (backlog), `docs/lessons/for-ai.md`,
`src/kit/`, `tests/` (public API, flat), `src/<module>/*.test.byn` (private names), `testdata/`, `scripts/`
(`scripts/INDEX.md`), `docs/{specs,plans,architecture,decisions,laws}/`.

## Starting work

1. Read `work/status/current.md`. That is the task. If it is empty, read `work/tasklist.md`.
2. Read `docs/lessons/for-ai.md` before touching anything — it is where the last session put
   what it wished it had known.
3. Branch off `dev`. Never commit to `dev` or `main`.

## Context economy

- **One task per session.** When it is done, or the context passes about 100k tokens, write the handoff in
  `work/status/current.md` (goal, state, next step, files, traps; under 40 lines) and tell the owner to start a new session.
- **Search, don't read** `work/todo.md`, `CHANGELOG.md`, `scripts/INDEX.md`, `work/archive/`, `docs/handoffs/`
  and `benchmarks/`: `rg`, then read only the matching lines.
- **Cap output.** `git log --oneline -20`, `git diff --stat` before a diff of named files, `git status -sb`,
  `| head` / `| tail` on anything long.
- `.ignore` hides generated and old files from `rg`/`fd`; name the directory (or `rg -u`) to search them.

## Finishing a task

Before any merge, load the `finish` skill (`.pi/skills/finish/SKILL.md`) and do every step: tasklist, status
window, todo, lessons, structure audit, laws, generated files.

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
- **Platform-bug sweeps.** After each release, and before starting on a new platform or OS version, a `research`
  worker looks for known OS and framework bugs in what we use, into `~/research/<date>-lawh-platform-bugs/`; findings
  that touch our code go to `work/todo.md`.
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
