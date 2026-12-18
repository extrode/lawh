#!/bin/bash
# what: data grid research (docs/architecture/015): serves every web candidate in ~/Developer/research/grids with vite
#       on port 5199 (/ag-grid/, /glide/, ...). Installs the workspace first when node_modules is missing.
# use:  scripts/research/grid-bench/web-serve.sh   (foreground; Ctrl-C stops)
set -euo pipefail
GRIDS="${GRIDS:-$HOME/Developer/research/grids}"
cd "$GRIDS"
[ -d node_modules ] || PUPPETEER_SKIP_DOWNLOAD=1 pnpm install
exec pnpm exec vite --port "${PORT:-5199}" --strictPort
