#!/bin/bash
# what: render gallery controls and their real AppKit twins into off-screen bitmaps, then check geometry and state changes.
# use: BAYAN=<pinned bayan> bash scripts/look-matrix-macos.sh [--out <dir>] [--only <control>]
# Needs macOS, swiftc, and Python 3 with Pillow. No window ordering, input injection, or screen recording.
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(uname -s)" = Darwin ] || { echo 'look matrix requires macOS' >&2; exit 2; }
python3 -c 'from PIL import Image' || { echo 'look matrix requires Python 3 with Pillow' >&2; exit 2; }
out=
only=()
while (( $# )); do
  case "$1" in
    --out) out=${2:?--out needs a directory}; shift 2 ;;
    --only) only=(--only "${2:?--only needs a control id}"); shift 2 ;;
    *) echo "unexpected option: $1" >&2; exit 2 ;;
  esac
done
[ -n "$out" ] || out=$(mktemp -d "${TMPDIR:-/tmp}/lawh-look-matrix.XXXXXX")
mkdir -p "$out"
out=$(cd "$out" && pwd)
echo "look matrix: $out"
bayan=${BAYAN:-}
[ -n "$bayan" ] || bayan=$(bash scripts/install-bayan.sh)
runner=()
command -v memguard >/dev/null && runner=(memguard run --)
# A caller already holding a memguard slot must not acquire a second one.
[ "${LAWH_LOOK_BUILD_GUARDED:-0}" != 1 ] || runner=()
"${runner[@]+"${runner[@]}"}" "$bayan" build demo/gallery/main.byn --mode debug -o "$out/gallery" >"$out/build-lawh.log" 2>&1 || {
  grep -A 8 '^error' "$out/build-lawh.log" | head -60 >&2 || true
  exit 2
}
swiftc -O -o "$out/appkit-gallery" native-twins/macos/shared/twin.swift \
  native-twins/macos/appkit-gallery/{main,look-probe}.swift >"$out/build-appkit.log" 2>&1 || {
  tail -30 "$out/build-appkit.log" >&2
  exit 2
}
python3 scripts/look-matrix-macos.py "$out" "${only[@]+"${only[@]}"}"
