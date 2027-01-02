#!/bin/bash
# what: build every main.byn tracked by git outside tests/ (the drivers, demos and tools that `bayan test` never builds)
#       and docs/guide/ (scripts/guide-check.sh) into tmp/build-check/, JOBS (default 3) at a time.
#       Prints "ok <path>" or "FAIL <path>" with its first 5 error lines, in a fixed order. Exit 0 when all build, 1 otherwise.
#       --core builds only the targets in `core` below, for this host: a quick check while coding, not a release pass.
#       --full-link builds (links) every target, including non-executed proofs, prototypes, and bench tools that
#       default mode verifies with `bayan check`.
# use:  [JOBS=3] bash scripts/build-check.sh [--core|--full-link]
set -uo pipefail
cd "$(dirname "$0")/.."
mode=${1:-all}
case $mode in
  all|--core|--full-link) ;;
  *) echo "usage: build-check.sh [--core|--full-link]" >&2; exit 2 ;;
esac
core="demo/gallery/main.byn demo/hello/main.byn demo/editor/main.byn demo/grid-edit/main.byn driver/main.byn tools/budget/main.byn"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] || { echo "build-check: no bayan; set BAYAN" >&2; exit 1; }
# This tree's programs outgrow Bayān's default cache cap (2048 MB), and builds then evict each other.
export BAYAN_CACHE_MAX_MB=${BAYAN_CACHE_MAX_MB:-8192}
# Large monolithic C compiles under concurrent jobs can exceed Bayān's default 600 s timeout.
export BAYAN_CC_TIMEOUT_S=${BAYAN_CC_TIMEOUT_S:-1800}
out=tmp/build-check
jobs=${JOBS:-3}
mkdir -p "$out/logs"
rm -f "$out"/logs/*
n=0
# build_one <n> <label> <src> <dest> [target]: writes logs/<n>.out (the report) and logs/<n>.rc (0 or 1).
build_one() {
  local id=$1 label=$2 src=$3 dest=$4 target=${5:-} log
  local args=("$src" -o "$dest")
  [ -z "$target" ] || args+=(--target "$target")
  if log=$("$bayan" build "${args[@]}" 2>&1); then
    echo "ok $label" >"$out/logs/$id.out"
    echo 0 >"$out/logs/$id.rc"
  else
    { echo "FAIL $label"; echo "$log" | grep -m5 '^error' | sed 's/^/  /'; } >"$out/logs/$id.out"
    echo 1 >"$out/logs/$id.rc"
  fi
}
# check_one <n> <label> <src>: fast semantic check (`bayan check`) without C codegen/link.
check_one() {
  local id=$1 label=$2 src=$3 log
  if log=$("$bayan" check "$src" 2>&1); then
    echo "ok $label (check)" >"$out/logs/$id.out"
    echo 0 >"$out/logs/$id.rc"
  else
    { echo "FAIL $label (check)"; echo "$log" | grep -m5 '^error' | sed 's/^/  /'; } >"$out/logs/$id.out"
    echo 1 >"$out/logs/$id.rc"
  fi
}
# Starts a job in the background, holding at most $jobs running.
spawn() {
  while [ "$(jobs -rp | wc -l)" -ge "$jobs" ]; do wait -n 2>/dev/null || sleep 0.2; done
  build_one "$@" &
}
spawn_check() {
  while [ "$(jobs -rp | wc -l)" -ge "$jobs" ]; do wait -n 2>/dev/null || sleep 0.2; done
  check_one "$@" &
}
files=$core
[ "$mode" = --core ] || files=$(git ls-files '*main.byn' | grep -Ev '^(tests|docs/guide)/')
for f in $files; do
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
  # Non-executed proofs, prototypes, and bench tools only need `bayan check` unless --full-link is requested.
  if [ "$mode" = all ]; then
    case $f in
      examples/proof-*|prototypes/*|tools/alloc-count/*|tools/controls-bench/*|tools/gridbench/*|tools/gridcols/*)
        n=$((n + 1))
        spawn_check $n "$f" "$src"
        continue
        ;;
    esac
  fi
  # The Windows spikes (spec 022) are all `comptime if Target.os is .windows`: they build for Windows only.
  target=
  case $f in tools/windows-spike/*) target=windows-x64 ;; esac
  n=$((n + 1))
  spawn $n "$f" "$src" "$out/$name" $target
done
if [ "$mode" != --core ]; then
  # Everything outside kit.platform.macos must build for the other targets (plan 2026-12-12-007).
  for target in linux-x64 windows-x64; do
    n=$((n + 1))
    spawn $n "tools/budget/main.byn --target $target" tools/budget/main.byn "$out/budget-$target" "$target"
  done
  # The gallery with the Windows host (spec 022 R56): kit.platform.native imports both hosts, so the macOS one must link too.
  n=$((n + 1))
  spawn $n "demo/gallery/main.byn --target windows-x64" demo/gallery/main.byn "$out/gallery-windows-x64" windows-x64
fi
wait
status=0
for ((i = 1; i <= n; i++)); do
  cat "$out/logs/$i.out"
  [ "$(cat "$out/logs/$i.rc" 2>/dev/null)" = 0 ] || status=1
done
exit $status
