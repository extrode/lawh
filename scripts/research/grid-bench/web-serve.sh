#!/bin/bash
# what: data grid research (docs/architecture/015): builds every web candidate in ~/Developer/extrode.com/research/grids for
#       production (vite build, multi-page) and serves dist/ on port 5199 (/ag-grid/, /glide/, ...) with vite preview.
#       Installs with --ignore-scripts first when node_modules is missing (esbuild's postinstall needs no network then).
# use:  scripts/research/grid-bench/web-serve.sh   (foreground; Ctrl-C stops)
set -euo pipefail
GRIDS="${GRIDS:-$HOME/Developer/extrode.com/research/grids}"
cd "$GRIDS"
[ -d node_modules ] || PUPPETEER_SKIP_DOWNLOAD=1 pnpm install --ignore-scripts --prefer-offline
./node_modules/.bin/vite build --logLevel warn
exec ./node_modules/.bin/vite preview --port "${PORT:-5199}" --strictPort
