#!/usr/bin/env bash
# what: build the website and serve it at http://localhost:8000 (or the port given) until Ctrl-C.
# use:  bash scripts/site-preview.sh [port]
set -euo pipefail
cd "$(dirname "$0")/.."
port=${1:-8000}
bash scripts/site-build.sh
echo "site-preview: http://localhost:$port"
exec python3 -m http.server "$port" --bind 127.0.0.1 --directory dist/site
