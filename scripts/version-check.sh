#!/usr/bin/env bash
# what: checks that package.byn and src/kit/version/version.byn (Lawh.version()) report the same version.
# use:  bash scripts/version-check.sh
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
. scripts/release/version.sh

pkg=$(lawh_version .)
src=$(lawh_source_version .)
if [[ -z $pkg || -z $src || $pkg != "$src" ]]; then
  echo "version-check: mismatch: package.byn='$pkg', src/kit/version/version.byn='$src'" >&2
  exit 1
fi
