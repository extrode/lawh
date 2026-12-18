#!/usr/bin/env bash
# Cleanup of every worktree whose commit is merged into dev, written 2026-12-17.
# For each listed worktree: checks again that its HEAD is in dev and that it has no changes, then
# `git worktree remove` (never --force, never rm -rf) and, when it is on a branch, `git branch -d`
# (lowercase: git refuses a branch not merged). Detached worktrees have no branch to delete.
# Also the detached checkout a 2026-12-17 Midad ui-fuzz trial used (tmp/session-1217/midad-copy/.deps/lawh).
# Left out on purpose: .worktrees/worker-lawh-stdio-clip (merged, but 10 modified files and 2 untracked),
# and six unmerged worktrees (chore/demo-int, feat/008-text-torture, feat/009-buffer-spike,
# chore/worker-007-t13, chore/worker-011-plan, chore/worker-lawh-dclick).
#
#   bash scripts/cleanup/merged-worktrees.sh      # dry run, changes nothing
#   bash scripts/cleanup/merged-worktrees.sh -e   # remove them
set -euo pipefail

execute=0
for arg in "$@"; do
    case "$arg" in
        -e|--execute) execute=1 ;;
        -d|-n|--delete|--dry-run) printf '%s: not a flag. A bare run is the dry run; -e acts (deletes are soft: git branch -d, folders to ~/.Trash)\n' "$arg"; exit 2 ;;
        *) printf 'unknown argument: %s\n' "$arg"; exit 2 ;;
    esac
done

repo="$(cd "$(dirname "$0")/../.." && pwd)"
if [ "$(git -C "$repo" rev-parse --show-toplevel)" != "$repo" ]; then
    printf 'refuse: %s is not the top of a git checkout.\n' "$repo"; exit 1
fi
if [ "$(git -C "$repo" branch --show-current)" != "dev" ]; then
    printf 'refuse: the main checkout is not on dev (git branch -d checks merged into it).\n'; exit 1
fi

# path <TAB> branch ("-" for detached)
worktrees=(
    "$repo/tmp/session-1217/midad-copy/.deps/lawh	-"
    "$HOME/.pi/neon/worktrees/lawh-202612161256-m9cs	neon/202612161256-m9cs"
    "$HOME/.pi/neon/worktrees/lawh-202612161500-a4rg	neon/202612161500-a4rg"
    "$repo/../lawh-base	-"
    "$repo/../lawh-mid	-"
    "$repo/../lawh-p2	feat/p8-step1-marked"
    "$repo/.worktrees/budget-before-012	-"
    "$repo/.worktrees/chore-bayan-052-pin	chore/bayan-052-pin"
    "$repo/.worktrees/chore-bayan-053-pin	chore/bayan-053-pin"
    "$repo/.worktrees/chore-boomerang-mirror	chore/boomerang-mirror"
    "$repo/.worktrees/docs-session-2026-12-10	docs/session-2026-12-10"
    "$repo/.worktrees/docs-session-2026-12-11	docs/session-2026-12-11"
    "$repo/.worktrees/docs-session-2026-12-12	docs/session-2026-12-12"
    "$repo/.worktrees/feat-001-node-table	feat/001-node-table"
    "$repo/.worktrees/feat-002-bidi	feat/002-bidi"
    "$repo/.worktrees/feat-002-graphemes-width	feat/002-graphemes-width"
    "$repo/.worktrees/feat-011-standard-controls	feat/011-standard-controls"
    "$repo/.worktrees/feat-012-localization	feat/012-localization"
    "$repo/.worktrees/feat-demos-path-deps	feat/demos-path-deps"
    "$repo/.worktrees/feat-host-row-keys	feat/host-row-keys"
    "$repo/.worktrees/feat-split-mouse-steps	feat/split-mouse-steps"
    "$repo/.worktrees/fix-driven-control-text	fix/driven-control-text"
    "$repo/.worktrees/fix-driven-edge-click	fix/driven-edge-click"
    "$repo/.worktrees/fix-driven-text-flags	fix/driven-text-flags"
    "$repo/.worktrees/fix-driver-line-too-long	fix/driver-line-too-long"
    "$repo/.worktrees/fix-fs-capability-scripts	fix/fs-capability-scripts"
    "$repo/.worktrees/fix-gallery-pseudo-note	fix/gallery-pseudo-note"
    "$repo/.worktrees/fix-review-2026-12-10-1	fix/review-2026-12-10-1"
    "$repo/.worktrees/fix-review-2026-12-12-2	fix/review-2026-12-12-2"
    "$repo/.worktrees/fix-review-2026-12-12-3	fix/review-2026-12-12-3"
    "$repo/.worktrees/fix-review-2026-12-12-4	fix/review-2026-12-12-4"
    "$repo/.worktrees/fix-review-2026-12-12-5	fix/review-2026-12-12-5"
    "$repo/.worktrees/fix-stdio-host-clipboard	fix/stdio-host-clipboard"
    "$repo/.worktrees/p3-052-check	fix/review-2026-12-12-1"
    "$repo/.worktrees/worker-005-fix-a	chore/worker-005-fix-a"
    "$repo/.worktrees/worker-005-fix-b	chore/worker-005-fix-b"
    "$repo/.worktrees/worker-005-fix-c	chore/worker-005-fix-c"
    "$repo/.worktrees/worker-005-t1	chore/worker-005-t1"
    "$repo/.worktrees/worker-005-t11	chore/worker-005-t11"
    "$repo/.worktrees/worker-005-t12	chore/worker-005-t12"
    "$repo/.worktrees/worker-005-t13	chore/worker-005-t13"
    "$repo/.worktrees/worker-005-t14	chore/worker-005-t14"
    "$repo/.worktrees/worker-005-t15	chore/worker-005-t15"
    "$repo/.worktrees/worker-005-t2	chore/worker-005-t2"
    "$repo/.worktrees/worker-005-t3	chore/worker-005-t3"
    "$repo/.worktrees/worker-005-t4	chore/worker-005-t4"
    "$repo/.worktrees/worker-005-t6	chore/worker-005-t6"
    "$repo/.worktrees/worker-005-t7	chore/worker-005-t7"
    "$repo/.worktrees/worker-005-t8	chore/worker-005-t8"
    "$repo/.worktrees/worker-005-t9	chore/worker-005-t9"
    "$repo/.worktrees/worker-ax-focus-probe	chore/worker-ax-focus-probe"
    "$repo/.worktrees/worker-callbacks-probe	chore/worker-callbacks-probe"
    "$repo/.worktrees/worker-lawh-011-t3a	chore/worker-lawh-011-t3a"
    "$repo/.worktrees/worker-lawh-011-t9	chore/worker-lawh-011-t9"
)

done_n=0; skipped=0
for entry in "${worktrees[@]}"; do
    path="${entry%%$'\t'*}"; branch="${entry#*$'\t'}"
    if [ ! -d "$path" ]; then printf 'gone     %s\n' "$path"; continue; fi
    head="$(git -C "$path" rev-parse HEAD)"
    if ! git -C "$repo" merge-base --is-ancestor "$head" dev; then
        printf 'SKIP     %s: HEAD %s is not in dev\n' "$path" "${head:0:7}"; skipped=$((skipped+1)); continue
    fi
    if [ -n "$(git -C "$path" status --porcelain)" ]; then
        printf 'SKIP     %s: has changes\n' "$path"; skipped=$((skipped+1)); continue
    fi
    if [ "$execute" = 1 ]; then
        git -C "$repo" worktree remove "$path"
        if [ "$branch" != "-" ]; then git -C "$repo" branch -d "$branch"; fi
        printf 'removed  %s %s\n' "$path" "$branch"
    else
        if [ "$branch" = "-" ]; then printf 'would    git worktree remove %s (detached, no branch)\n' "$path"
        else printf 'would    git worktree remove %s; git branch -d %s\n' "$path" "$branch"; fi
    fi
    done_n=$((done_n+1))
done
[ "$execute" = 1 ] && git -C "$repo" worktree prune
printf '%s: %d worktrees, %d skipped%s\n' "$([ "$execute" = 1 ] && echo done || echo 'dry run')" "$done_n" "$skipped" "$([ "$execute" = 1 ] || echo '; -e to act')"
