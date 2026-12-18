#!/usr/bin/env bash
# what: ships release X.Y.Z from branch release/X.Y.Z (docs/releasing.md): preflight, merge to main --no-ff, annotated
#       tag vX.Y.Z, package.sh and notes.sh at the tag, merge main back to dev, push main, dev and the tag to origin
#       (never boomerang), then the GitHub release on extrode/lawh (--prerelease while major is 0). Dry run by default.
# use:  bash scripts/release/ship.sh X.Y.Z [--execute] [--skip-gates]   run in the main checkout, not a worktree
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
die() { echo "ship: $*" >&2; exit 1; }

v=${1:?usage: ship.sh X.Y.Z [--execute] [--skip-gates]}; shift
execute=0 gates=""
for a in "$@"; do
  case $a in --execute) execute=1 ;; --skip-gates) gates=--skip-gates ;; *) die "unknown flag $a" ;; esac
done
pre=""; [[ $v == 0.* ]] && pre=--prerelease
notes=dist/notes-$v.md
steps=(
  "bash scripts/release/preflight.sh $v${gates:+ $gates}"
  "git fetch origin"
  "git checkout main"
  "git merge --ff-only origin/main"
  "git merge --no-ff release/$v -m 'release: $v'"
  "git tag -a v$v -m 'Lawh $v'"
  "bash scripts/release/package.sh $v"
  "bash scripts/release/notes.sh $v > $notes"
  "git checkout dev"
  "git merge --ff-only origin/dev"
  "git merge --no-ff main -m 'merge: main after $v'"
  "git push origin main dev refs/tags/v$v"
  "gh release create v$v -R extrode/lawh --title 'Lawh $v' $pre --notes-file $notes dist/lawh-$v-*.tar.gz dist/SHA256SUMS"
)
if [[ $execute == 0 ]]; then
  echo "ship: dry run; --execute runs:"
  printf '  %s\n' "${steps[@]}"
  exit 0
fi
for s in "${steps[@]}"; do
  echo "ship: $s"
  bash -c "$s" || die "stopped at: $s (fix, then run the remaining steps by hand)"
done
echo "ship: $v released: https://github.com/extrode/lawh/releases/tag/v$v"
