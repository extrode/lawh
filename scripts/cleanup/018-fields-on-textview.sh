#!/usr/bin/env bash
# Cleanup for spec 018 T24 (fields on the text view), written 2026-12-30.
# Records files inspected for retirement after moving `UiField` onto `StringTextSource` and `TextIme`.
#
# Retained for now (spec 018 plan steps 1-2 / R31):
#   - src/kit/ui/edit/field.byn   (`TextField` stays as the public facade and holds the editing/layout core used by
#                                  unchanged spec 006 / 015 tests and `StringTextSource`)
#   - src/kit/ui/edit/layout.byn  (`FieldLayout`, shared by `TextField` and `UiField`)
#   - src/kit/ui/edit/view.byn    (`FieldView`, used by spec 006 demos and tests until plan step 3)
#
# No tracked source files are retired in steps 1-2; this script removes nothing today and exits 0 in both dry-run and
# `--execute` / `-e` modes.
#
#   bash scripts/cleanup/018-fields-on-textview.sh      # dry run, changes nothing
#   bash scripts/cleanup/018-fields-on-textview.sh -e   # execute
set -euo pipefail

execute=0
case "${1:-}" in
    -e|--execute) execute=1 ;;
    "") ;;
    -d|-n|--delete|--dry-run) printf '%s: not a flag. A bare run is the dry run; -e or --execute acts\n' "$1"; exit 2 ;;
    *) printf 'unknown argument: %s\n' "$1"; exit 2 ;;
esac

repo="$(cd "$(dirname "$0")/../.." && pwd)"
if [ "$(git -C "$repo" rev-parse --show-toplevel)" != "$repo" ]; then
    printf 'refuse: %s is not the top of a git checkout.\n' "$repo"
    exit 1
fi

retired=()

if [ "${#retired[@]}" -eq 0 ]; then
    printf 'skip:  0 retired files in spec 018 T24 (TextField facade and FieldLayout retained per R31)\n'
    exit 0
fi

for rel in "${retired[@]}"; do
    path="$repo/$rel"
    [ -e "$path" ] || continue
    if [ "$execute" -eq 1 ]; then
        printf 'remove: %s\n' "$rel"
        git -C "$repo" rm -q -- "$rel"
    else
        printf 'would remove: %s\n' "$rel"
    fi
done
exit 0
