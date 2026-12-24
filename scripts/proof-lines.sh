#!/usr/bin/env bash
# what: count the lines of code in files: neither blank nor only a comment (spec 019, "The proof gate").
# use:  bash scripts/proof-lines.sh <file>…    a line for each, `<count> <file>`; run `bayan format` on them first
set -euo pipefail
[ $# -gt 0 ] || { echo "use: bash scripts/proof-lines.sh <file>…" >&2; exit 2; }
for f in "$@"; do
  # Bayān has only `//` comments (`///` too).
  awk -v f="$f" '!/^[[:space:]]*($|\/\/)/ { n++ } END { print n + 0, f }' "$f"
done
