#!/usr/bin/env bash
# what: a text view answers another process through the accessibility API (spec 018 T20b): text, lines, ranges, boxes and
#       selection of a small text and of a 200 MB one, inside its mirror and outside it. No VoiceOver, no input. macOS.
# use:  BAYAN=<bayan> bash scripts/with-screen.sh --watching bash scripts/ax-text-check-macos.sh   # exit 0 = holds
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname)" == Darwin ]] || { echo "ax-text-check-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:?set BAYAN to a bayan}
dir=$PWD/tmp/ax-text-check
mkdir -p "$dir"
swiftc -O scripts/ax/axprobe.swift -o "$dir/axprobe"
"$dir/axprobe" check
"$bayan" build demo/text-ax/main.byn -o "$dir/text-ax" >"$dir/build.log" 2>&1 || { tail -20 "$dir/build.log" >&2; exit 1; }
pid=""
trap '[[ -z "$pid" ]] || kill "$pid" 2>/dev/null || true' EXIT
bad=0
for size in small big; do
  echo "ax-text-check: $size"
  args=(); [[ $size == small ]] || args=(big)
  "$dir/text-ax" ${args[@]+"${args[@]}"} >/dev/null 2>"$dir/$size.err" &
  pid=$!
  "$dir/axprobe" text "$pid" "$size" || bad=1
  kill -0 "$pid" 2>/dev/null || { echo "ax-text-check: the app died" >&2; tail -20 "$dir/$size.err" >&2; bad=1; }
  kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; pid=""
done
[[ $bad == 0 ]] && echo "ax-text-check: small and 200 MB text answer right" || exit 1
