#!/bin/bash
# Frees disk space: merged, clean worktrees; build outputs in the rest; old scratch in tmp/.
# Dry run by default; --execute / -e deletes. Branches are never deleted.
set -u

run=0
case "${1:-}" in
  -e | --execute) run=1 ;;
  '') ;;
  *)
    echo "usage: $0 [--execute|-e]" >&2
    exit 2
    ;;
esac

root=$(cd "$(dirname "$0")/../.." && pwd -P)
cd "$root" || exit 1
total=0
busy=$(lsof -w -d cwd -Fn 2>/dev/null | sed -n 's/^n//p' | sort -u)

size() { du -sk "$1" 2>/dev/null | cut -f1; }
gb() { awk -v k="$1" 'BEGIN { printf "%.2f GB", k / 1048576 }'; }
in_use() { printf '%s\n' "$busy" | awk -v d="$1" '$0 == d || index($0, d "/") == 1 { f = 1 } END { exit !f }'; }
merged() {
  for ref in dev main feat/020-controls fix/midad-asks; do
    git merge-base --is-ancestor "$1" "$ref" 2>/dev/null && return 0
  done
  return 1
}
drop() { # path, label
  [ -e "$1" ] || return 0
  k=$(size "$1")
  total=$((total + k))
  echo "  $(gb "$k")  $2  $1"
  [ "$run" = 1 ] && rm -rf -- "$1"
}

echo "== worktrees"
while read -r wt; do
  [ "$wt" = "$root" ] && continue
  [ -d "$wt" ] || continue
  case "$wt" in
    */.worktrees/ctl | */.worktrees/midad-asks | */.worktrees/dev-merge)
      echo "  keep (current work)  $wt"
      continue
      ;;
  esac
  if in_use "$wt"; then
    echo "  keep (a process is running in it)  $wt"
    continue
  fi
  head=$(git -C "$wt" rev-parse HEAD 2>/dev/null) || continue
  dirty=$(git -C "$wt" status --porcelain 2>/dev/null)
  if [ -z "$dirty" ] && merged "$head"; then
    k=$(size "$wt")
    total=$((total + k))
    echo "  $(gb "$k")  remove (merged, clean)  $wt"
    [ "$run" = 1 ] && git worktree remove "$wt"
  else
    why=unmerged
    [ -n "$dirty" ] && why="uncommitted changes"
    echo "  keep ($why), clear its build output  $wt"
    drop "$wt/out" build
    drop "$wt/dist" build
  fi
done <<EOF
$(git worktree list --porcelain | sed -n 's/^worktree //p')
EOF

echo "== build output (main checkout and current work)"
for wt in "$root" "$root"/.worktrees/ctl "$root"/.worktrees/midad-asks "$root"/.worktrees/dev-merge; do
  if [ "$wt" != "$root" ] && in_use "$wt"; then
    echo "  skip (in use)  $wt"
    continue
  fi
  drop "$wt/out" build
  drop "$wt/dist" build
done

echo "== old scratch in tmp/ (tmp/bayan, notes and reports stay)"
for d in tmp/worker-out tmp/bayan-pathdeps tmp/landed-* tmp/session-1217/midad-trial \
  tmp/session-1217/midad-copy tmp/session-1217/midad-vend tmp/ui-check; do
  drop "$root/$d" scratch
done

[ "$run" = 1 ] && git worktree prune
echo "total: $(gb "$total")"
[ "$run" = 1 ] || echo "dry run; nothing deleted. Run again with --execute."
