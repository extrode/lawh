#!/usr/bin/env bash
# Cleanup for spec 005 (style compiler), written 2026-12-10 by the /implement 005 run.
# Removes the worker worktrees .worktrees/worker-005-* that the build used. Their branches
# (chore/worker-005-*) are kept: this script deletes no branch.
#
#   bash scripts/cleanup/005-style-compiler.sh      # dry run, changes nothing
#   bash scripts/cleanup/005-style-compiler.sh -e   # remove the worktrees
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
        "$repo"/.worktrees/worker-005-*) ;;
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
[ "$found" -eq 0 ] && printf 'skip:  no .worktrees/worker-005-* worktree left\n'

# 3. Prune stale registrations.
if [ "$execute" -eq 1 ]; then
    git -C "$repo" worktree prune
fi

# 4. Remaining state.
printf '\nworktrees now:\n'
git -C "$repo" worktree list

if [ "$execute" -eq 1 ] && [ "$failed" -eq 1 ]; then exit 1; fi
exit 0
