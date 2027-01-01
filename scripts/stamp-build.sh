#!/usr/bin/env bash
# what: writes the build id (git short SHA, plus `-dirty` when the tree has changes) into src/kit/version/build-gen.byn,
#       which `Lawh.buildId()` reads; `--reset` restores the committed placeholder (no stamp, id `unknown`).
#       The stamp changes on every commit, so the committed file stays the placeholder: a fresh clone and `bayan test`
#       build without this script. Scripts that build a demo stamp, build, then reset (trap), leaving the tree clean.
#       Outside a git checkout, or with no git, it stamps nothing. With LAWH_NO_STAMP=1 (release-check.sh) it
#       leaves the file alone: a stamp makes every program build again.
# use:  bash scripts/stamp-build.sh | bash scripts/stamp-build.sh --reset
set -euo pipefail
[[ ${LAWH_NO_STAMP:-} != 1 ]] || exit 0
cd "$(dirname "$0")/.."
gen=src/kit/version/build-gen.byn
stamp=""
if [[ ${1:-} != --reset ]]; then
  stamp=$(git rev-parse --short=7 HEAD 2>/dev/null) || exit 0
  [[ -z $(git status --porcelain -- . ":!$gen" 2>/dev/null) ]] || stamp="$stamp-dirty"
fi
sed -i.bak -E "s/^string lawhBuildStamp\(\) => \".*\"/string lawhBuildStamp() => \"$stamp\"/" "$gen"
rm -f "$gen.bak"
