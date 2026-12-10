#!/usr/bin/env bash
# what: decision 2026-12-10-002: `Renderer.render` is the only caller of `Table.service()`. `service()` hands over and
#       clears the paint and removed ids, so a second caller (a layout or style pass) would take them first and the
#       renderer would never damage a removed node's old bounds. Fails on any `.service(` call in src/, demo/ or
#       tools/ (unit tests excluded) outside src/kit/ui/render/recorder.byn. Exit 0 when that file is the only one.
# use:  bash scripts/check-service-callers.sh
set -euo pipefail
cd "$(dirname "$0")/.."
allowed='src/kit/ui/render/recorder.byn'
calls=$(grep -rnE '\.service\(' --include='*.byn' src demo tools 2>/dev/null | grep -vE '\.test\.byn:' || true)
bad=$(printf '%s\n' "$calls" | grep -v "^$allowed:" | grep -v '^$' || true)
if [ -n "$bad" ]; then
  echo "Table.service() has a caller besides $allowed (decision 2026-12-10-002):" >&2
  echo "$bad" >&2
  echo "fix: let Renderer.render service the table and pass on the ids it got." >&2
  exit 1
fi
n=$(printf '%s\n' "$calls" | grep -c "^$allowed:" || true)
[ "$n" -ge 1 ] || { echo "check-service-callers: $allowed no longer calls service(); update this check" >&2; exit 1; }
echo "check-service-callers: only $allowed services the table ($n call)"
