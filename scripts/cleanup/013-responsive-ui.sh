#!/usr/bin/env bash
# Cleanup for spec 013 (responsive UI), written 2026-12-14 by the /implement 013 run.
# 1. Removes the worktrees the build left: .worktrees/worker-013-* and .worktrees/docs-session-2026-12-13.
#    Their branches are kept and listed: this script deletes no branch.
# 2. Removes 013 scratch under tmp/ (worker outputs, review criteria, probes, screenshots, wlt1 copies),
#    after checking that git tracks nothing under each.
# 3. With --remove-wlt1-bench as well: removes C:\Users\Sy\lawh-bench on wlt1 over ssh (the Bayan 0.5.3
#    copy and the lawh checkout used for the headless budget runs). Irreversible, so it has its own flag.
#
#   bash scripts/cleanup/013-responsive-ui.sh                          # dry run, changes nothing
#   bash scripts/cleanup/013-responsive-ui.sh -e                       # local items
#   bash scripts/cleanup/013-responsive-ui.sh -e --remove-wlt1-bench   # local items and the wlt1 dir
set -euo pipefail

execute=0
wlt1=0
for arg in "$@"; do
    case "$arg" in
        -e|--execute) execute=1 ;;
        --remove-wlt1-bench) wlt1=1 ;;
        -d|-n|--delete|--dry-run) printf '%s: not a flag. A bare run is the dry run; -e acts (deletes are soft: git branch -d, folders to ~/.Trash)\n' "$arg"; exit 2 ;;
        *) printf 'unknown argument: %s\n' "$arg"; exit 2 ;;
    esac
done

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
        "$repo"/.worktrees/worker-013-*|"$repo"/.worktrees/docs-session-2026-12-13) ;;
        *) continue ;;
    esac
    found=1
    branch="$(git -C "$path" branch --show-current 2>/dev/null || true)"
    if [ -n "$branch" ] && git -C "$repo" merge-base --is-ancestor "refs/heads/$branch" dev 2>/dev/null; then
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
[ "$found" -eq 0 ] && printf 'skip:  no 013 worktree left\n'

# 3. Scratch under tmp/.
found=0
for path in "$repo"/tmp/landed-013-* "$repo"/tmp/landed-worker-013-* \
            "$repo"/tmp/landed-rv013-* "$repo"/tmp/landed-worker-rv013-* \
            "$repo"/tmp/013 "$repo"/tmp/013-* "$repo"/tmp/review-013-criteria*.md "$repo"/tmp/rv013-fixed \
            "$repo"/tmp/gallery-* "$repo"/tmp/t7-* "$repo"/tmp/build-check-* \
            "$repo"/tmp/wlt1 "$repo"/tmp/clockprobe "$repo"/tmp/driver-latency; do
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
[ "$found" -eq 0 ] && printf 'skip:  no 013 scratch left under tmp/\n'

# 4. Remote bench dir on wlt1 (second flag).
if [ "$wlt1" -eq 1 ] && [ "$execute" -eq 1 ]; then
    printf 'remove: wlt1 C:\\Users\\Sy\\lawh-bench\n'
    if ! ssh -o BatchMode=yes wlt1 'if (Test-Path C:\Users\Sy\lawh-bench) { Remove-Item -Recurse -Force C:\Users\Sy\lawh-bench; "removed" } else { "skip: already gone" }'; then
        printf '  failed: ssh to wlt1. Left alone.\n'
        failed=1
    fi
else
    printf 'would remove (needs -e --remove-wlt1-bench): wlt1 C:\\Users\\Sy\\lawh-bench\n'
fi

# 5. Prune stale registrations.
if [ "$execute" -eq 1 ]; then
    git -C "$repo" worktree prune
fi

# 6. Remaining state. Branches are listed, never deleted.
printf '\n013 branches kept:\n'
git -C "$repo" branch --list 'chore/worker-013-*' 'chore/worker-rv013-*' 'docs/session-2026-12-13' 'feat/013-*'
printf '\nworktrees now:\n'
git -C "$repo" worktree list | grep -E 'worker-013|docs-session-2026-12-13' || printf '  (no 013 worktree)\n'

if [ "$execute" -eq 1 ] && [ "$failed" -eq 1 ]; then exit 1; fi
exit 0
