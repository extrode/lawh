---
name: finish
description: Lawh's checklist for finishing a task. Use before merging any branch, when a task or tasklist is done, or when asked to wrap up.
---

# Finishing a task

Every one of these, in the same branch as the work, before the merge:

1. Tick the task in `work/tasklist.md`.
2. Roll the window: `current.md` -> `previous.md`, `next.md` -> `current.md`, next unchecked
   tasklist entry -> `next.md`. `/status roll` does this.
3. Anything found and not fixed goes to `work/todo.md` as one line. Not a fix, not a silence.
4. Anything learned the hard way goes to `docs/lessons/for-ai.md` or its topic file.
5. Check the files are still where `docs/repo-map.md` says they are, and named the way it says:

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
