#!/usr/bin/env bash
# what: Lawh demos on macOS: builds the Lawh program and the Swift host, then opens the window.
#
#   scripts/demo-macos.sh                                   # the BiDi caret demo; arrows move the caret
#   scripts/demo-macos.sh --demo window                     # the styled first window (demo/window/)
#   scripts/demo-macos.sh --snapshot <png> --keys right,... # render off-screen to a PNG and exit
#
# Needs bayan (scripts/install-bayan.sh, pinned v0.4.4) and Xcode's swiftc. Builds into out/demo/. The Swift host
# is a temporary stand-in until Bayān FFI (docs/architecture/001-platform-boundary.md).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "demo-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
if [[ -z "$bayan" ]]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[[ -n "$bayan" ]] || { echo "demo-macos.sh: no bayan; run scripts/install-bayan.sh and set BAYAN" >&2; exit 2; }

demo=bidi-caret
if [[ "${1:-}" == --demo ]]; then
  demo=${2:-}
  [[ "$demo" == bidi-caret || "$demo" == window ]] || { echo "demo-macos.sh: --demo takes bidi-caret or window" >&2; exit 2; }
  shift 2
fi

mkdir -p out/demo
log=out/demo/build.log
"$bayan" build "demo/$demo/main.byn" -o out/demo/lawh-bidi-caret-core >"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "demo-macos.sh: bayan build failed (full log: $log)" >&2; exit 1; }
xcrun swiftc -O -o out/demo/lawh-bidi-caret demo/bidi-caret/macos/main.swift >>"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "demo-macos.sh: swiftc failed (full log: $log)" >&2; exit 1; }

extra=()
[[ "$demo" == window ]] && extra=(--size 900x560 --title "Lawh — first window")
exec out/demo/lawh-bidi-caret --program "$root/out/demo/lawh-bidi-caret-core" ${extra[@]+"${extra[@]}"} "$@"
