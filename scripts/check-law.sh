#!/usr/bin/env bash
# what: Runs the proof of one law: the tests whose names start with "<id>:" (docs/laws/). Exits non-zero when none ran.
# Usage: scripts/check-law.sh L001
set -euo pipefail
cd "$(dirname "$0")/.."
id=${1:?usage: check-law.sh <law id>}
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] || { echo "check-law: no bayan; set BAYAN" >&2; exit 1; }
# `--only` matches a substring, so the tests declared with the prefix (a spec number may stand before it) must all run.
declared=$(grep -rhcE "^test \"([0-9]{3} )?$id:" tests | paste -sd+ - | bc)
[ "$declared" -gt 0 ] || { echo "check-law: no test named $id: in tests/" >&2; exit 1; }
out=$("$bayan" test --only "$id:" 2>&1) || { echo "$out" | tail -20; exit 1; }
echo "$out" | tail -3
echo "$out" | grep -qE "(^|[^0-9])$declared passed" \
  || { echo "check-law: $declared test(s) start with $id: but a different number ran" >&2; exit 1; }
