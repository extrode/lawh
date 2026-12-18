#!/usr/bin/env bash
# what: The controls gallery on macOS: builds demo/gallery/main.byn and opens its window, every kit control with a live
#       English / Arabic / Pseudo switch (docs/plans/2026-12-13-008-controls-gallery.md).
# use:  scripts/gallery-macos.sh [args…]       args go to the app: --size WxH, --title, --locales <dir>, --fake-host <script>
#
# Needs a bayan with `extern c` (BAYAN, or scripts/install-bayan.sh). Builds into out/demo/lawh-gallery.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "gallery-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
if [[ -z "$bayan" ]]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[[ -n "$bayan" ]] || { echo "gallery-macos.sh: no bayan; run scripts/install-bayan.sh and set BAYAN" >&2; exit 2; }

mkdir -p out/demo
log=out/demo/gallery-build.log
bash scripts/stamp-build.sh                      # the build id Lawh.buildId() reports; reset after the build
"$bayan" build demo/gallery/main.byn -o out/demo/lawh-gallery >"$log" 2>&1 \
  || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "gallery-macos.sh: bayan build failed (full log: $log)" >&2; exit 1; }
bash scripts/stamp-build.sh --reset
exec out/demo/lawh-gallery --locales src/demos/gallery/locales "$@"
