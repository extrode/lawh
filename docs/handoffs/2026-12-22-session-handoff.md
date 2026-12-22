# Handoff 2026-12-22: V3 done, lessons compacted

Branch: `feat/grid-group-headers-icon-view` (not yet merged to `dev`). Working tree clean after the final commit.
Next session: read this, `work/status/next.md`, `docs/lessons/for-ai.md` (new format), AGENTS.md "Owner preferences".

## Shipped this session
1. **Plan 014 V3** (tasklist ticked; see `work/status/previous.md`).
   - Public API: `ICells.groupHeaderCount(grid)` (default 0), `groupHeaderRow(grid, at:)` (default -1), `GridOrder.headerCount`/`headerRow`, `enum GridStickyGroups { pushUp, swap, off }`, `ui.setGridStickyGroups(grid, to:)` (default `.pushUp`).
   - Merges: `bf9676c2` (Sol), `346d68b2` (Opus follow-up).
   - Results: 2,828 tests, l10n fresh, Neon re-review merge-ready, All laws hold (36 enacted, 19 proposed).
   - Board line updated to done; Dalil can adopt the API.
2. **`docs/lessons/for-ai.md` compacted.** It went from 60 KB / 167 bullets to ≈19.4 KB / 6 capped sections (merges `6ff503a3`, `78f9e154`, plus small fixes).
   - Audit map: `docs/lessons/2026-12-22-for-ai-compaction-map.md`.
   - Owner preferences moved to AGENTS.md `## Owner preferences`.
   - 15 file-specific traps moved into code comments.
   - The owner made decisions A–E (in the playbook below). **Owner sign-off on the final text is still pending**; he has the file open.
3. **Outside the repo (uncommitted in `~/.claude`; ask the owner before committing):**
   - `~/.claude/docs/worker-workflow.md`: new section "Gotchas met in repos" (the worker.js entries moved out of Lawh's lessons).
   - `~/.claude/docs/lessons-compaction-playbook.md`: a portable playbook so other repos (Bayān, Midad, …) can do the same compaction. The owner hands it to each project.

## Owner instructions in force
- **Delegate to Claude workers** (Opus `lead` / `builder`), not Sol/GPT/others, until told otherwise. The Claude subscription was at 4% of its 7-day window (2026-12-22), and the router silently remapped `lead` to DeepSeek, so use **`lead-api` / `builder-api` with a budget**. The owner chose this ("a"). Check `pi-worker meta <id>` for a `remapNote`.
- Never kill running work.
- Open things for the owner in the foreground (`open -a Firefox …`).
- Spend this session (Anthropic API): lessons $6.16, V3 follow-up $2.62. Sol (ChatGPT plan) $4.40.

## Open / next (owner's call)
- Owner sign-off on the lessons rewrite and the AGENTS.md preferences section.
- Commit the two `~/.claude/docs` files once the owner OKs it.
- Merge `feat/grid-group-headers-icon-view` → `dev` (AGENTS flow; Plan 014 V1–V3 are all done).
- Old worktrees `tmp/menu-key-equivalents`, `tmp/sol-menu-keys`, `tmp/sol-v2b` are flagged by structure-audit. Cleanup is written for the owner as a script, never run.
- Midad M1 native golden and the driven ui-check still need an unlocked screen.
- Mockups (`tmp/v3-options/`) and review files (`tmp/lessons-review/`) are git-ignored scratch; keep them or delete them.
