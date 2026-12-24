#!/usr/bin/env bash
# what: move old entries of tmp/ (16 GB of git-ignored scratch) to ~/.Trash — context-efficiency work, 2026-12-24
# Lists top-level tmp/ entries not modified for 7 days (by the newest file inside). Worktrees are left alone: a
# folder holding a `.git` file is skipped (see merged-worktrees.sh for those).
#
#   bash scripts/cleanup/tmp-2026-12-24.sh      # dry run, changes nothing
#   bash scripts/cleanup/tmp-2026-12-24.sh -e   # move them to ~/.Trash
set -euo pipefail

execute=0
for arg in "$@"; do
    case "$arg" in
        -e|--execute) execute=1 ;;
        -d|-n|--delete|--dry-run) printf '%s: not a flag. A bare run is the dry run; -e acts\n' "$arg"; exit 2 ;;
        *) printf 'unknown argument: %s\n' "$arg"; exit 2 ;;
    esac
done

repo="$(cd "$(dirname "$0")/../.." && pwd)"
[ "$(git -C "$repo" rev-parse --show-toplevel)" = "$repo" ] || { printf 'refuse: %s is not the top of a git checkout.\n' "$repo"; exit 1; }
git -C "$repo" check-ignore -q tmp/x || { printf 'refuse: tmp/ is not git-ignored.\n'; exit 1; }

trash="$HOME/.Trash/lawh-tmp-$(date +%Y%m%d-%H%M%S)"
n=0
for path in "$repo"/tmp/* "$repo"/tmp/.[!.]*; do
    [ -e "$path" ] || continue
    if [ -n "$(find "$path" -mtime -7 -print -quit)" ]; then continue; fi
    if [ -n "$(find "$path" -name .git -print -quit)" ]; then printf 'SKIP   %s: holds a git checkout\n' "${path#"$repo"/}"; continue; fi
    printf '%s  %s\n' "$(du -sh "$path" | cut -f1)" "${path#"$repo"/}"
    if [ "$execute" = 1 ]; then mkdir -p "$trash"; mv "$path" "$trash/"; fi
    n=$((n+1))
done
if [ "$execute" = 1 ]; then printf 'moved %d entries to %s; empty the Trash to free the space\n' "$n" "$trash"
else printf 'dry run: %d entries; -e to move them\n' "$n"; fi
du -sh "$repo/tmp"
