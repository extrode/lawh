#!/usr/bin/env bash
# Cleanup for spec 006 (text-editing defaults), written 2026-12-11 by the /implement 006 run.
# 1. Removes the worker worktrees .worktrees/worker-006-* the build left (a land that needed a hand merge
#    leaves its worktree). Their branches (chore/worker-006-*) are kept: this script deletes no branch.
# 2. Removes the moved worker outputs tmp/worker-out/006-* and tmp/landed-worker-006-*, after checking
#    that git tracks nothing under them.
#
#   bash scripts/cleanup/006-text-editing-defaults.sh      # dry run, changes nothing
#   bash scripts/cleanup/006-text-editing-defaults.sh -e   # remove them
set -euo pipefail

execute=0
case "${1:-}" in
    -e|--execute) execute=1 ;;
    "") ;;
    -d|-n|--delete|--dry-run) printf '%s: not a flag. A bare run is the dry run; -e acts (deletes are soft: git branch -d, folders to ~/.Trash)\n' "$1"; exit 2 ;;
    *) printf 'unknown argument: %s\n' "$1"; exit 2 ;;
esac

repo="$(cd "$(dirname "$0")/../.." && pwd)"
failed=0

# 1. Gate: run from the lawh main checkout.
if [ "$(git -C "$repo" rev-parse --show-toplevel)" != "$repo" ]; then
    printf 'refuse: %s is not the top of a git checkout.\n' "$repo"
    exit 1
fi

# 2. Worktrees: git worktree remove each, never rm -rf; remove refuses a dirty tree.
found=0
while IFS= read -r line; do
    path="${line#worktree }"
    case "$path" in
        "$repo"/.worktrees/worker-006-*) ;;
        *) continue ;;
    esac
    found=1
    branch="$(git -C "$path" branch --show-current 2>/dev/null || true)"
    if git -C "$repo" merge-base --is-ancestor "refs/heads/$branch" dev 2>/dev/null; then
        state="merged into dev"
    else
        state="NOT merged into dev (branch kept either way)"
    fi
    if [ "$execute" -eq 1 ]; then
        printf 'remove: %s (%s, %s)\n' "$path" "$branch" "$state"
        if ! git -C "$repo" worktree remove "$path"; then
            printf '  refused: worktree has changes. Left alone.\n'
            failed=1
        fi
    else
        printf 'would remove: %s (%s, %s)\n' "$path" "$branch" "$state"
    fi
done < <(git -C "$repo" worktree list --porcelain | grep '^worktree ')
[ "$found" -eq 0 ] && printf 'skip:  no .worktrees/worker-006-* worktree left\n'

# 3. Moved worker outputs under tmp/.
found=0
for path in "$repo"/tmp/worker-out/006-* "$repo"/tmp/landed-worker-006-*; do
    [ -e "$path" ] || continue
    found=1
    rel="${path#"$repo"/}"
    if [ -n "$(git -C "$repo" ls-files -- "$rel")" ]; then
        printf 'refuse: %s holds files tracked by git. Propose it as a commit instead. Left alone.\n' "$rel"
        failed=1
        continue
    fi
    if [ "$execute" -eq 1 ]; then
        printf 'remove: %s\n' "$rel"
        rm -rf -- "$path"
    else
        printf 'would remove: %s (%s)\n' "$rel" "$(du -sh "$path" | cut -f1)"
    fi
done
[ "$found" -eq 0 ] && printf 'skip:  no tmp/worker-out/006-* or tmp/landed-worker-006-* left\n'

# 4. Prune stale registrations.
if [ "$execute" -eq 1 ]; then
    git -C "$repo" worktree prune
fi

# 5. Remaining state.
printf '\nworktrees now:\n'
git -C "$repo" worktree list

if [ "$execute" -eq 1 ] && [ "$failed" -eq 1 ]; then exit 1; fi
exit 0
