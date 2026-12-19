#!/usr/bin/env bash
# what: Builds the caret comparison in docs/assets/research/caret-compare-2026-12-19/: the macOS NSTextView probe,
#       the Lawh probe on dev (this tree) and on the spec 015 branch (a `git archive` copy under tmp/, never a checkout
#       of it), then renders the frames. Off-screen only: no window reaches the screen and no input is posted.
#
#   bash tools/caret-compare/run.sh [<branch>]    # branch defaults to neon/202612182108-t60z
#
# Needs BAYAN (or scripts/install-bayan.sh) and Xcode's swift. Exit 1 on a failed build.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"
branch=${1:-neon/202612182108-t60z}
bayan=${BAYAN:-$(bash scripts/install-bayan.sh 2>/dev/null)}
size=28
out=docs/assets/research/caret-compare-2026-12-19
work=tmp/caret-compare
mkdir -p "$out/data" "$work"
rm -rf "$work/b015" && mkdir -p "$work/b015/tools/caret-compare"
git archive "$branch" | tar -x -C "$work/b015"
cp tools/caret-compare/probe-015.byn "$work/b015/tools/caret-compare/"

"$bayan" build tools/caret-compare/probe-dev.byn -o "$work/probe-dev" >"$work/build-dev.log" 2>&1 \
  || { tail -30 "$work/build-dev.log" >&2; exit 1; }
(cd "$work/b015" && "$bayan" build tools/caret-compare/probe-015.byn -o ../probe-015 >../build-015.log 2>&1) \
  || { tail -30 "$work/build-015.log" >&2; exit 1; }

for c in mixed empty; do
  # The empty case's NSTextView is as wide as the frame's text area (natural alignment puts the Arabic line right).
  width=$([[ $c == mixed ]] && echo 600 || echo 100)
  swift tools/caret-compare/macos-probe.swift "$size" "$c" "$width" >"$out/data/$c-macos.txt"
  "$work/probe-dev" "$size" "$c" >"$out/data/$c-dev.txt"
  "$work/probe-015" "$size" "$c" >"$out/data/$c-015.txt"
done
swift tools/caret-compare/render.swift "$out" "$size"
echo "caret-compare: wrote $out"
