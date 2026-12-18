#!/usr/bin/env bash
# Cleanup before github.com/extrode/lawh goes public, written 2026-12-18.
# Deletes the two stale branches on origin, both fully merged into origin/dev on 2026-12-09:
#   feat/002-bidi, feat/002-graphemes-width
# Each is checked again first: it must exist on origin and have no commit that origin/dev lacks.
# Nothing else is deleted. Local branches and worktrees are scripts/cleanup/merged-worktrees.sh's job.
#
#   bash scripts/cleanup/public-release.sh      # dry run, changes nothing
#   bash scripts/cleanup/public-release.sh -e   # delete them on origin
set -euo pipefail

execute=0
for arg in "$@"; do
    case "$arg" in
        -e|--execute) execute=1 ;;
        *) printf 'unknown argument: %s (a bare run is the dry run; -e acts)\n' "$arg"; exit 2 ;;
    esac
done

repo="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$repo"
branches=(feat/002-bidi feat/002-graphemes-width)

git fetch -q origin dev
for b in "${branches[@]}"; do
    sha=$(git ls-remote --heads origin "refs/heads/$b" | cut -f1)
    if [ -z "$sha" ]; then
        printf 'skip   %s: not on origin\n' "$b"; continue
    fi
    git fetch -q origin "refs/heads/$b" || { printf 'skip   %s: fetch failed\n' "$b"; continue; }
    ahead=$(git rev-list --count origin/dev..FETCH_HEAD)
    if [ "$ahead" != 0 ]; then
        printf 'skip   %s: %s commit(s) not in origin/dev\n' "$b" "$ahead"; continue
    fi
    if [ "$execute" = 1 ]; then
        git push origin --delete "$b"
        printf 'done   %s (was %s)\n' "$b" "${sha:0:7}"
    else
        printf 'would  git push origin --delete %s (at %s, merged into origin/dev)\n' "$b" "${sha:0:7}"
    fi
done
[ "$execute" = 1 ] || printf 'Dry run: nothing was changed. Run with -e to delete.\n'
