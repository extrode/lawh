#!/usr/bin/env bash
# what: decision 2026-12-10-002: `Renderer.render` is the only caller of `Table.service()`. `service()` hands over and
#       clears the paint and removed ids, so a second caller (a layout or style pass) would take them first and the
#       renderer would never damage a removed node's old bounds. Fails on any `.service(` call in src/, demo/ or
#       tools/ (unit tests excluded) outside src/kit/ui/render/recorder.byn, on more than one call there, or on a call
#       outside `render`.
#       Proof of law L014. Exit 0 when `Renderer.render` holds the only call.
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
[ "$n" -eq 1 ] || { echo "check-service-callers: $allowed calls service() $n times; only Renderer.render may, once" >&2; exit 1; }
# The one call must sit in `render`: the nearest method declaration above it.
line=$(printf '%s\n' "$calls" | grep "^$allowed:" | cut -d: -f2)
owner=$(awk -v L="$line" 'NR < L && /^[[:space:]]*(public )?(static )?[A-Za-z<>?]+ [a-zA-Z]+\(/ { m = $0 } END { print m }' "$allowed")
case "$owner" in
  *" render("*) ;;
  *) echo "check-service-callers: the service() call in $allowed:$line is not in Renderer.render ($owner)" >&2; exit 1 ;;
esac
echo "check-service-callers: only Renderer.render services the table ($allowed:$line)"
