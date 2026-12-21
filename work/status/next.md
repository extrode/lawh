# Next Task: Design sticky and group-aware icon layouts

**Task:** Design sticky group headers and a group-aware model-row/icon-row mapping

**From:** work/tasklist.md V3 and the 2026-12-21 entries in `work/todo.md`

## Problems to solve
- Table group headers currently scroll naturally; no scroll-to-current-group connection exists for a sticky overlay.
- Icon mode currently skips group rows and leaves blank icon slots; headers do not sit above their groups.
- Any mapping must preserve viewport-bounded work for very large row counts.

## What to do
1. Choose the row-kind/group index and its update/invalidation rules before changing geometry.
2. Specify sticky damage and RTL behavior, plus icon-group hit-testing, navigation, copy and AX records.
3. Write the plan and tests first; then implement painting and gallery coverage.

## Dependencies
- V2 (real icon images) can land independently in the existing icon grid.
