#!/bin/bash
# what: run tools/style/compile.byn (spec 005 R12a). Bayān 0.4.4 scripts find modules only next to the entry file,
#       so the tool is staged beside a link to src/kit under tmp/style-tool/ (as scripts/check-style.sh does).
# use:  bash scripts/style-compile.sh <entry.css> <out.byn> [module name]
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
[ $# -ge 2 ] || { echo "use: bash scripts/style-compile.sh <entry.css> <out.byn> [module name]"; exit 2; }
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash "$root/scripts/install-bayan.sh" 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.4.4 or set BAYAN"; exit 1; }
stage="$root/tmp/style-tool"
mkdir -p "$stage"
ln -sfn "$root/src/kit" "$stage/kit"
cp "$root/tools/style/compile.byn" "$stage/compile.byn"
cp "$root/package.byn" "$stage/package.byn"
exec "$bayan" run "$stage/compile.byn" -- "$@"
