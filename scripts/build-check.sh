#!/bin/bash
# what: build every main.byn tracked by git outside tests/ (the drivers, demos and tools that `bayan test` never builds)
#       into tmp/build-check/. Prints "ok <path>" or "FAIL <path>" with the first error line. Exit 0 when all build, 1 otherwise.
# use:  bash scripts/build-check.sh
set -uo pipefail
cd "$(dirname "$0")/.."
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] || { echo "build-check: no bayan; set BAYAN" >&2; exit 1; }
out=tmp/build-check
mkdir -p "$out"
status=0
for f in $(git ls-files '*main.byn' | grep -v '^tests/'); do
  name=$(dirname "$f" | tr / -)
  src=$f
  if [ "$f" = driver/look-goldens/main.byn ]; then
    # It has no scenes of its own: stage it after tests/look-scenes.test.byn as scripts/check-look.sh --goldens does.
    stage=$out/stage-look-goldens
    mkdir -p "$stage"
    ln -sfn "$PWD/src/kit" "$stage/kit"
    cp package.byn "$stage/package.byn"
    parts="tests/look-scenes.test.byn $f"
    { echo '#!/usr/bin/env bayan'; grep -h '^import ' $parts | sort -u; grep -hv '^import ' $parts; } >"$stage/gen.byn"
    src=$stage/gen.byn
  fi
  if log=$("$bayan" build "$src" -o "$out/$name" 2>&1); then
    echo "ok $f"
  else
    echo "FAIL $f"
    echo "$log" | grep -m1 '^error' | sed 's/^/  /'
    status=1
  fi
done
# Everything outside kit.platform.macos must build for the other targets (plan 2026-12-12-007).
for target in linux-x64 windows-x64; do
  if log=$("$bayan" build tools/budget/main.byn --target "$target" -o "$out/budget-$target" 2>&1); then
    echo "ok tools/budget/main.byn --target $target"
  else
    echo "FAIL tools/budget/main.byn --target $target"
    echo "$log" | grep -m1 '^error' | sed 's/^/  /'
    status=1
  fi
done
exit $status
