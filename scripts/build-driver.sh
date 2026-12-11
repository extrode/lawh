#!/usr/bin/env bash
# what: builds lawh-driver (driver/main.byn, spec 007 T11), the protocol v1 server on stdin and stdout, into
#       out/driver/lawh-driver (or the path given) and prints that path. macOS only: the driver reads AX and posts
#       CGEvents.
#
#   BAYAN=<bayan with extern c> scripts/build-driver.sh [<out path>]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "build-driver.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "build-driver.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }
out=${1:-out/driver/lawh-driver}
mkdir -p "$(dirname "$out")"
log="$(dirname "$out")/build.log"
"$bayan" build driver/main.byn -o "$out" >"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "build-driver.sh: bayan build failed (full log: $log)" >&2; exit 1; }
echo "$out"
