#!/bin/bash
# what: check run-time catalog loading through tools/l10n/load.byn (spec 012, R11): a truncated, a bad-UTF-8 and a missing
#       catalog file each exit 0, give exactly one REPORT: line across two loads, and fall back (the dev marker, or the
#       compiled source text with --release); the intact messages of the truncated file still show the file's text.
# use:  bash scripts/catalog-load-check.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.5.6 or set BAYAN"; exit 1; }
status=0
fx=testdata/l10n/run-time

# run <file> <id> [--release]: sets $out (stdout) and checks exit 0 and one REPORT: line.
run() {
  local file=$1 id=$2; shift 2
  out=$("$bayan" run tools/l10n/load.byn -- --file "$file" --tag en --id "$id" "$@" 2>/dev/null) || { echo "$file $id $*: exit $?"; status=1; }
  [ "$(printf '%s\n' "$out" | grep -c '^REPORT:')" -eq 1 ] || { echo "$file $id $*: want exactly one REPORT: line"; status=1; }
  out=$(printf '%s\n' "$out" | grep -v '^REPORT:' || true)
}
want() { [ "$out" = "$1" ] || { echo "$file $id $*: got \"$out\", want \"$1\""; status=1; }; }

for kind in truncated bad-utf8 missing; do
  file=$fx/$kind/en.ftl
  id=late; run "$file" late;            want "⟦late⟧"
  id=late; run "$file" late --release;  want "Late text from the source"
  id=hello; run "$file" hello --release
  if [ "$kind" = truncated ]; then
    want "Hello from the file"
    id=hello; run "$file" hello;        want "Hello from the file"
  else
    want "Hello from the source"
    id=hello; run "$file" hello;        want "⟦hello⟧"
  fi
done
[ $status -eq 0 ] && echo "catalog loading: truncated, bad-UTF-8 and missing files fall back and report once"
exit $status
