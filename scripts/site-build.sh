#!/usr/bin/env bash
# what: build the website (lawh.extrode.com) from site/ into dist/site/, then check every internal link.
#       Needs only Node (18 or later). The Pages workflow runs this same script.
# use:  bash scripts/site-build.sh [out-dir]          default dist/site
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-dist/site}
node scripts/site-build.mjs "$out"
node scripts/site-check-links.mjs "$out"
