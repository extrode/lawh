#!/usr/bin/env bash
# what: bundle the CodeMirror 6 harness (web/cm6-entry.js) with esbuild into $R/codemirror/app/, linking $R/files.
#       The registry was too slow to install from (2026-12-18), so packages come from NODE_PATH (an existing
#       node_modules holding @codemirror/{state,view,commands,language,lang-javascript} and esbuild).
# use:  NODE_PATH=/path/to/node_modules web-build.sh       # R=~/Developer/extrode.com/research/editors
set -euo pipefail
R="${R:-$HOME/Developer/extrode.com/research/editors}"; here="$(cd "$(dirname "$0")" && pwd)"
: "${NODE_PATH:?set NODE_PATH to a node_modules with @codemirror/* and esbuild}"
app="$R/codemirror/app"; mkdir -p "$app"; cp "$here/web/index.html" "$app/"; ln -sfn "$R/files" "$app/files"
esb="$(find -L "$NODE_PATH" -maxdepth 5 -path '*esbuild*/bin/esbuild' -type f 2>/dev/null | head -1)"
NODE_PATH="$NODE_PATH" "$esb" "$here/web/cm6-entry.js" --bundle --minify --format=iife --outfile="$app/bundle.js" --log-level=warning
ls -la "$app/bundle.js"
