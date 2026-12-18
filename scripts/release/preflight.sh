#!/usr/bin/env bash
# what: refuses to ship X.Y.Z unless the tree is clean, on branch release/X.Y.Z, tag vX.Y.Z is free, CHANGELOG.md has
#       `## [X.Y.Z] — YYYY-MM-DD`, and package.byn and README.md both say X.Y.Z; then runs scripts/release-check.sh.
# use:  bash scripts/release/preflight.sh X.Y.Z [--skip-gates]   --skip-gates: checks only, no gates (loud warning)
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
. scripts/release/version.sh
die() { echo "preflight: $*" >&2; exit 1; }

v=${1:?usage: preflight.sh X.Y.Z [--skip-gates]}
skip=0; [[ ${2:-} == --skip-gates ]] && skip=1
lawh_valid_version "$v" || die "'$v' is not X.Y.Z"
[[ -z $(git status --porcelain) ]] || die "tree is dirty"
branch=$(git rev-parse --abbrev-ref HEAD)
[[ $branch == "release/$v" ]] || die "on '$branch', not release/$v"
! git rev-parse -q --verify "refs/tags/v$v" >/dev/null || die "tag v$v already exists"
grep -Eq "^## \[$v\] — [0-9]{4}-[0-9]{2}-[0-9]{2}$" CHANGELOG.md || die "CHANGELOG.md has no '## [$v] — YYYY-MM-DD' (run cut.sh $v)"
[[ $(lawh_version .) == "$v" ]] || die "package.byn says '$(lawh_version .)', not $v"
[[ $(lawh_source_version .) == "$v" ]] || die "src/kit/version/version.byn says '$(lawh_source_version .)', not $v"
[[ $(lawh_readme_version .) == "$v" ]] || die "README.md says '$(lawh_readme_version .)', not $v"
echo "preflight: $v checks pass (branch, clean, changelog, versions; Bayān $(lawh_bayan_version .))"

if [[ $skip == 1 ]]; then
  printf '\n!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n' >&2
  printf '!!  --skip-gates: release-check.sh NOT run. %s is UNVERIFIED.  !!\n' "$v" >&2
  printf '!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n\n' >&2
  exit 0
fi
bash scripts/release-check.sh || die "release-check.sh failed (logs in tmp/release-check/)"
echo "preflight: $v ready to ship"
