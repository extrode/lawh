#!/usr/bin/env bash
# Branch and worktree cleanup, written 2026-12-18 (owner-approved; supersedes public-release.sh).
# Loses no work:
#   (a) a branch, detached worktree or origin head whose commit is in dev is deleted (`git branch -d`,
#       `git worktree remove` without --force, `git push origin --delete`);
#   (b) an unmerged branch decided below as dropped gets an annotated tag `archive/<branch>` (the message says why),
#       then its worktree is removed and the branch ref deleted only while it still equals the tag
#       (`git update-ref -d <ref> <sha>`: `git branch -d` refuses an unmerged branch by design);
#   (c) anything else is left and printed as SKIP;
#   (d) a worktree in scope with uncommitted changes is first committed to its branch (`chore(wip): ...`).
# Never touched: jobs `pi-worker ls` shows as not cold (running, queued, idle), the worktree this runs from,
# dev, main, and remote `boomerang`. Branches waiting on a port (008 by lead-rdfq, 007-t13) are skipped until
# they are in dev; a re-run then deletes them under (a).
#
#   bash scripts/cleanup/branches-2026-12-18.sh             # dry run, changes nothing
#   bash scripts/cleanup/branches-2026-12-18.sh --execute   # act
set -euo pipefail

execute=0
for arg in "$@"; do
    case "$arg" in
        -e|--execute) execute=1 ;;
        -d|-n|--delete|--dry-run) printf '%s: not a flag. A bare run is the dry run; --execute acts\n' "$arg"; exit 2 ;;
        *) printf 'unknown argument: %s\n' "$arg"; exit 2 ;;
    esac
done

# 1. Safety gate --------------------------------------------------------------------------------------------------
here="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
repo="$(cd "$(git -C "$here" rev-parse --git-common-dir)/.." && pwd)"
base=dev
fail() { printf 'refuse: %s\n' "$1"; [ "$execute" = 1 ] && exit 1; exit 0; }
[ "$(git -C "$repo" branch --show-current)" = "$base" ] || fail "$repo is not on $base"
git -C "$repo" remote get-url origin | grep -q 'extrode/lawh' || fail "origin is not extrode/lawh"
command -v pi-worker >/dev/null || fail "pi-worker not found: cannot tell which workers are running"
g() { git -C "$repo" "$@"; }

# Jobs that are not cold own their worktree and branch.
live=" $(pi-worker ls 2>/dev/null | awk '$2 != "cold" {print $1}' | tr '\n' ' ') "
printf '== live workers (skipped):%s\n' "$live"

failed=0
act() { # act <description> <command...>
    local what="$1"; shift
    if [ "$execute" = 1 ]; then
        if "$@" >/dev/null 2>&1; then printf 'done     %s\n' "$what"
        else printf 'FAILED   %s\n' "$what"; failed=$((failed+1)); return 1; fi
    else printf 'would    %s\n' "$what"; fi
}

# 2. Decisions for unmerged branches ------------------------------------------------------------------------------
# Prints "archive<TAB>why" or "pending<TAB>why"; nothing for a branch with no decision (left alone).
decide() {
    case "$1" in
        chore/worker-lawh-stdio-clip) printf 'archive\tWIP stdio clipboard round trip (found dirty 12-17). Not merged: it wires the clipboard into the Swift stand-in host that P4 deletes, and adds console+suspend effects to Ui.handle/passOn; 529 dev commits behind.' ;;
        chore/worker-lawh-dclick) printf 'archive\tWorker stopped before the double-click fix (needs a scope decision); holds only two failing tests.' ;;
        chore/worker-011-plan) printf "archive\tEarly draft of 011-plan.md; dev's docs/specs/011-standard-controls/011-plan.md is this plan revised later (last changed 12-17)." ;;
        chore/demo-int) printf 'archive\tOnly an integration merge commit (feat/demo-macos-host into HEAD, 12-10); both parents are in dev.' ;;
        chore/dev-cli-and-parallel-build) printf 'archive\tPorted to dev in edd9b05 (parallel build-check, JOBS=4); scripts/dev.sh dropped on purpose.' ;;
        fix/render-unordered-chunk) printf 'archive\tRejected on purpose 2026-12-10: the fix paints display:none text.' ;;
        feat/009-buffer-spike) printf 'archive\t009 piece table/rope spike. Code dropped (Midad owns its buffer); results ported to docs/specs/009-text-field-engine/009-spike.md.' ;;
        chore/worker-009-*) printf 'archive\t009 spike worker branch, contained in archive/feat/009-buffer-spike. Code dropped; results doc ported to dev.' ;;
        chore/worker-007-t13) printf 'pending\tmerged on worker/lead-athq (feat(driver) merge); deleted by a re-run once that is in dev' ;;
        feat/008-text-torture|chore/worker-008-*|chore/worker-lawh-008-l022) printf 'pending\tlead-rdfq is porting 008; deleted by a re-run once the port is in dev' ;;
    esac
}

protected() { # protected <branch-or-empty> <worktree-path-or-empty>: why, or nothing
    local b="$1" p="$2"
    case "$b" in dev|main) printf 'base branch'; return ;; esac
    [ -n "$p" ] && [ "$p" = "$here" ] && { printf 'this script runs here'; return; }
    [ -n "$p" ] && [ "$p" = "$repo/.worktrees/feat-008-text-torture" ] && { printf 'lead-rdfq is porting 008'; return; }
    case "$b" in worker/*) case "$live" in *" ${b#worker/} "*) printf 'worker %s is %s' "${b#worker/}" "live"; return ;; esac ;; esac
    case "$p" in */worktrees/lawh-*) local id="${p##*/lawh-}"; case "$live" in *" $id "*) printf 'worker %s is live' "$id"; return ;; esac ;; esac
    # A branch made in the last 30 minutes outside a worker may be a live session's (a port, a fresh branch off dev).
    if [ -n "$b" ] && [ "${b#worker/}" = "$b" ]; then
        local made; made="$(g reflog show --date=unix --format=%gd "refs/heads/$b" 2>/dev/null | tail -1 | sed 's/.*{\(.*\)}/\1/')"
        case "$made" in ''|*[!0-9]*) ;; *) [ $(( $(date +%s) - made )) -ge 1800 ] || { printf 'made under 30 minutes ago'; return; } ;; esac
    fi
    return 0
}

# archive <branch> <sha> <why> [worktree]: tag, remove the worktree, then the branch ref goes only while it still
# equals the tag.
archive() {
    local b="$1" sha="$2" why="$3" path="${4:-}" t="archive/$1"
    local have; have="$(g rev-parse -q --verify "refs/tags/$t^{commit}" || true)"
    if [ -n "$have" ] && [ "$have" != "$sha" ]; then
        printf 'SKIP     %s: tag %s exists at another commit\n' "$b" "$t"; failed=$((failed+1)); return 1
    fi
    [ -n "$have" ] || act "git tag -a $t ${sha:0:7}  # $why" g tag -a "$t" -m "$why" "$sha" || return 1
    [ -z "$path" ] || act "git worktree remove $path" g worktree remove "$path" || return 1
    act "delete branch $b (was ${sha:0:7}, kept as $t)" g update-ref -d "refs/heads/$b" "$sha"
}

# 3. Worktrees ----------------------------------------------------------------------------------------------------
printf '\n== worktrees\n'
seen_branches=" "
while IFS=$'\t' read -r path ref; do
    [ "$path" = "$repo" ] && continue
    b="${ref#refs/heads/}"; [ "$ref" = "-" ] && b=""
    why="$(protected "$b" "$path" || true)"
    if [ -n "$why" ]; then printf 'SKIP     %s [%s]: %s\n' "$path" "${b:-detached}" "$why"; seen_branches+="$b "; continue; fi
    if [ ! -d "$path" ]; then printf 'gone     %s (pruned below)\n' "$path"; continue; fi
    # (d) uncommitted changes are committed first.
    if [ -n "$(git -C "$path" status --porcelain)" ]; then
        if [ -z "$b" ]; then printf 'SKIP     %s: detached with changes\n' "$path"; continue; fi
        act "commit uncommitted changes in $path to $b" \
            sh -c 'git -C "$1" add -A && git -C "$1" commit -q -m "chore(wip): keep uncommitted work found at the 2026-12-18 cleanup"' _ "$path" || continue
    fi
    sha="$(git -C "$path" rev-parse HEAD)"
    if g merge-base --is-ancestor "$sha" "$base"; then
        act "git worktree remove $path  # ${sha:0:7} in $base" g worktree remove "$path" || continue
        [ -n "$b" ] && { act "git branch -d $b" g branch -d "$b" || true; }
    elif [ -z "$b" ]; then
        t="archive/detached-$(basename "$path")-${sha:0:7}"
        act "git tag -a $t  # detached worktree not in $base" g tag -a "$t" -m "Detached worktree $path, not in $base at the 2026-12-18 cleanup" "$sha" \
            && act "git worktree remove $path" g worktree remove "$path" || true
    else
        d="$(decide "$b" || true)"
        case "${d%%$'\t'*}" in
            archive) archive "$b" "$sha" "${d#*$'\t'}" "$path" || true ;;
            pending) printf 'SKIP     %s [%s]: %s\n' "$path" "$b" "${d#*$'\t'}" ;;
            *) printf 'SKIP     %s [%s]: not in %s, no decision\n' "$path" "$b" "$base" ;;
        esac
    fi
    seen_branches+="$b "
done < <(g worktree list --porcelain | awk '/^worktree /{p=substr($0,10)} /^branch /{print p "\t" $2} /^detached/{print p "\t-"}')

# 4. Local branches without a worktree ----------------------------------------------------------------------------
printf '\n== branches\n'
for b in $(g for-each-ref --format='%(refname:short)' refs/heads/); do
    case "$seen_branches" in *" $b "*) continue ;; esac
    why="$(protected "$b" "" || true)"
    if [ -n "$why" ]; then printf 'SKIP     %s: %s\n' "$b" "$why"; continue; fi
    sha="$(g rev-parse "refs/heads/$b")"
    if g merge-base --is-ancestor "$sha" "$base"; then
        act "git branch -d $b  # ${sha:0:7} in $base" g branch -d "$b" || true
        continue
    fi
    d="$(decide "$b" || true)"
    case "${d%%$'\t'*}" in
        archive) archive "$b" "$sha" "${d#*$'\t'}" || true ;;
        pending) printf 'SKIP     %s: %s\n' "$b" "${d#*$'\t'}" ;;
        *) printf 'SKIP     %s: not in %s, no decision\n' "$b" "$base" ;;
    esac
done

# 5. origin heads (never boomerang) -------------------------------------------------------------------------------
printf '\n== origin\n'
while read -r sha ref; do
    b="${ref#refs/heads/}"
    case "$b" in main|dev) continue ;; esac
    g cat-file -e "$sha^{commit}" 2>/dev/null || g fetch -q origin "$ref" || true
    if g cat-file -e "$sha^{commit}" 2>/dev/null && g merge-base --is-ancestor "$sha" "$base"; then
        # The pre-push hook guards remote deletes; this one is approved and undoable from dev:
        # git push origin <sha>:refs/heads/<branch>.
        act "git push origin --delete $b  # ${sha:0:7} in $base; undo: git push origin $sha:refs/heads/$b" \
            env GIT_ALLOW_PROTECTED=1 git -C "$repo" push -q origin --delete "$b" || true
    else
        printf 'SKIP     origin/%s: %s not in %s\n' "$b" "${sha:0:7}" "$base"
    fi
done < <(g ls-remote --heads origin)

# 6. Remaining state ----------------------------------------------------------------------------------------------
[ "$execute" = 1 ] && g worktree prune
printf '\n== worktrees\n'; g worktree list
printf '\n== branches\n'; g branch
printf '\n== archive tags\n'; g tag -l 'archive/*'
printf '\n== origin heads\n'; g ls-remote --heads origin
if [ "$execute" = 1 ]; then
    [ "$failed" = 0 ] || { printf '\n%d action(s) failed\n' "$failed"; exit 1; }
else
    printf '\nDry run: nothing was changed. --execute acts.\n'
fi
