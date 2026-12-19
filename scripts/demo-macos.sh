#!/usr/bin/env bash
# what: Lawh demos on macOS: builds the demo and opens its window. The window, text and input go through Bayān FFI
#       (kit.platform's native backend), so no Swift process runs.
#
#   scripts/demo-macos.sh                                   # the BiDi caret demo; arrows move the caret
#   scripts/demo-macos.sh --demo window                     # the styled first window (demo/window/)
#   scripts/demo-macos.sh --demo editor                     # the bidi editor playground (demo/editor/)
#   scripts/demo-macos.sh --snapshot <png> --keys right,... # render off-screen to a PNG and exit
#   scripts/demo-macos.sh --stdio-host [--demo window] ...  # the old path: the Swift stand-in host over stdio
#
# Needs a bayan with `extern c` (BAYAN, or scripts/install-bayan.sh); --stdio-host also needs Xcode's swiftc. Builds
# into out/demo/. The Swift host stays until P4 deletes it (docs/architecture/001-platform-boundary.md).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "demo-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
if [[ -z "$bayan" ]]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[[ -n "$bayan" ]] || { echo "demo-macos.sh: no bayan; run scripts/install-bayan.sh and set BAYAN" >&2; exit 2; }

stdio=0
if [[ "${1:-}" == --stdio-host ]]; then
  stdio=1
  shift
fi
demo=bidi-caret
if [[ "${1:-}" == --demo ]]; then
  demo=${2:-}
  [[ "$demo" == bidi-caret || "$demo" == window || "$demo" == editor ]] \
    || { echo "demo-macos.sh: --demo takes bidi-caret, window or editor" >&2; exit 2; }
  shift 2
fi

mkdir -p out/demo
log=out/demo/build.log
bash scripts/stamp-build.sh                      # the build id Lawh.buildId() reports; reset after the build
"$bayan" build "demo/$demo/main.byn" -o out/demo/lawh-bidi-caret-core >"$log" 2>&1 \
  || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "demo-macos.sh: bayan build failed (full log: $log)" >&2; exit 1; }
bash scripts/stamp-build.sh --reset
[[ $stdio == 1 ]] || exec out/demo/lawh-bidi-caret-core "$@"
xcrun swiftc -O -o out/demo/lawh-bidi-caret demo/bidi-caret/macos/main.swift >>"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "demo-macos.sh: swiftc failed (full log: $log)" >&2; exit 1; }

extra=()
[[ "$demo" == window ]] && extra=(--size 900x560 --title "Lawh — first window")
exec out/demo/lawh-bidi-caret --program "$root/out/demo/lawh-bidi-caret-core" ${extra[@]+"${extra[@]}"} "$@" -- --stdio
