# Worker integration — 2026-12-24

Seven `--no-ff` merges on `integrate/worker-handoff-2026-12-24`, based on `dev` at `18e953dc`. All 129 local `worker/*` tips are reachable from the integration branch, including previously merged work and jobs that produced no commits of their own. Partial work is preserved, not approved for `dev`. No worker branches or worktrees were removed.

## Complete deliverables

| Merge | Deliverable | Evidence / next step |
|---|---|---|
| `10eccc24` | Gallery and typed-view baseline used by this worker batch | Ports gallery commands, menus, tips, grids, and other controls to the app API. This preserves the shared starting point, not completion of spec 019. |
| `c154f0d8` | Dalil batch rename (`lead-0ytx`) and Midad find in files (`lead-ffye`) proof gate | The three versions matched behavior on each screen. Markup saved 12% and 18% of lines, below the 30% bar on both; allocations were equal. [Decision 021](../decisions/2026-12-24-021-the-typed-api-is-the-api.md) keeps the typed API. |
| `b51df65b` | Standard-controls research and revised draft (`lead-f1gn`) | [Spec 020, plan, and tasks](../specs/020-complete-controls/020-spec.md) are ready for review. No implementation was part of this deliverable. |
| `36b1c6d1` | App-layer review (`lead-yud5`) | Fixes action ordering, focus, overlay behavior, and retained state, with regressions and fuzz coverage. Worker reported 63 targeted tests passing in safe mode; downstream app checks and the 200 MB copy retest remain open. |

## Incomplete deliverables preserved

| Merge | Work saved | Resume here |
|---|---|---|
| `694ddc98` | Live style reload (`lead-9anj`): spec, byte codec with validation, and faster CSS emission | [Spec 021 tasks](../specs/021-live-reload/021-tasks.md): T1–T3 done, T4–T10 open. The codec is not wired into the app. |
| `541b178a` | Grid review (`lead-bacw`): row identity, edit and gesture handling, copy timing, damage fixes, regression and diagnostic tests | Headless failures fixed in the follow-up below. |
| `cb44c9eb` | Text-view review (`lead-ryau`): page navigation, selection, edits, scrolling, and regressions | Log-follow failure fixed in the follow-up below. |

## No changes to merge

- Windows host spec 022 (`lead-1f61`, `lead-nduf`), accessibility spec 023 (`lead-8quy`, `lead-bt2l`), and app-author guide (`lead-1oub`, `lead-tlfk`): the attempts produced no commits beyond the gallery baseline. These assignments still need work.
- Earlier review attempts `lead-e9e4` (grid), `lead-wudr` (text), and `lead-qznj` (app layer) also produced no commits. Their later attempts are listed above.
- Other topic branches with no outstanding worker commits were not merged.

## Integration checks

- Initial Bayān 0.5.8 suite: **3,196 passed; 4 failed** (`018 R4a` and `gridzz 0`, `1`, `2`).
- `git diff --check`, `l10n-check.sh`, `check-style.sh`, and `check-look.sh` passed. The static audit found proofs for all 36 enacted laws.
- The follow-up structure audit reported 0 errors and 28 warnings, including external worktrees, naming and numbering, and a stale script index. No cleanup was performed.

## Follow-up

- Grid scroll offsets now clamp against the new content size after rows shrink. A click in blank space uses the last drawn frame rather than selecting a row inserted since that frame. The temporary `gridzz` tests became named mixed-update regressions without dropping seeds.
- A log following the end now reserves space for a horizontal bar discovered during layout. The seeded test checks the last row against the visible bar or the band bottom.
- Bayān 0.5.8 headless suite: **3,203 passed, 0 failed**. Keep the branch off `dev` until the remaining integration checks, Dalil/Midad checks, and 200 MB copy retest are done.
