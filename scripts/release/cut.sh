#!/usr/bin/env bash
# what: prepares release X.Y.Z in the working tree (docs/releasing.md): CHANGELOG.md's `## [Unreleased]` body becomes
#       `## [X.Y.Z] — <today>` under an empty Unreleased, and package.byn plus its README mirror say X.Y.Z.
#       Edits files only; never commits, tags or pushes. Refuses an empty Unreleased or an existing X.Y.Z section.
# use:  bash scripts/release/cut.sh X.Y.Z
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$root/scripts/release/version.sh"
die() { echo "cut: $*" >&2; exit 1; }

v=${1:?usage: cut.sh X.Y.Z}
lawh_valid_version "$v" || die "'$v' is not X.Y.Z"
cl="$root/CHANGELOG.md"
grep -q '^## \[Unreleased\]' "$cl" || die "CHANGELOG.md has no '## [Unreleased]'"
! grep -q "^## \[$v\]" "$cl" || die "CHANGELOG.md already has a [$v] section"
body=$(awk '/^## \[Unreleased\]/ {on=1; next} on && /^## \[/ {exit} on' "$cl")
[[ -n ${body//[[:space:]]/} ]] || die "the Unreleased section is empty; nothing to release"

today=$(date +%F)
awk -v head="## [$v] — $today" '
  /^## \[Unreleased\]/ { print; print ""; print head; on=1; lead=1; next }
  on && /^## \[/ { on=0; if (blanks) print "" }
  on { if ($0 ~ /^[[:space:]]*$/) { if (!lead) blanks++; next }
       if (lead) print ""; else for (; blanks > 0; blanks--) print ""
       lead=0; blanks=0; print; next }
  { print }
' "$cl" > "$cl.tmp"
mv "$cl.tmp" "$cl"
lawh_set_version "$root" "$v"
echo "cut: CHANGELOG [$v] — $today; package.byn and README say $v. Review, then commit on release/$v."
