#!/usr/bin/env bash
# what: Proof of law L005: no module under src/kit/ui/raster/ imports anything outside the display-list whitelist
# (the contract module kit.ui.render.contract, kit.core, the standard library), directly or through the modules it
# imports, so raster never reaches the node table (kit.ui.node). Prints each offending import path and exits 1.
set -euo pipefail
cd "$(dirname "$0")/.."
allowed='^(kit\.ui\.render\.contract|kit\.core(\.[a-z.]+)?|std(\.[a-z.]+)?)$'

# The modules one module imports: the `import` lines of the .byn files directly in its directory.
imports_of() {
  local dir="src/${1//.//}"
  [ -d "$dir" ] || return 0
  find "$dir" -maxdepth 1 -name '*.byn' -print0 | sort -z \
    | xargs -0 grep -hE '^[[:space:]]*import[[:space:]]' \
    | sed -E 's/^[[:space:]]*import[[:space:]]+([A-Za-z0-9_.]+).*/\1/' | sort -u || true
}

files=$(find src/kit/ui/raster -name '*.byn' | sort)
bad=""
# Direct imports, reported with file and line.
direct=$(grep -HnE '^[[:space:]]*import[[:space:]]' $files \
  | grep -vE 'import[[:space:]]+(kit\.ui\.render\.contract|kit\.core(\.[a-z.]+)?|std(\.[a-z.]+)?)[[:space:]]*$' || true)
[ -z "$direct" ] || bad="$direct"

# Transitive imports: walk the import graph from kit.ui.raster; every module reached must be on the whitelist.
seen=" kit.ui.raster "
queue="kit.ui.raster"
# Import path per module, one "module=path" line each (plain strings: macOS ships bash 3.2, which has no `declare -A`).
via="kit.ui.raster=kit.ui.raster"
via_of() { printf '%s\n' "$via" | sed -n "s/^$1=//p" | head -n 1; }
while [ -n "$queue" ]; do
  set -- $queue; m=$1; shift; queue="$*"
  for d in $(imports_of "$m"); do
    case "$seen" in *" $d "*) continue ;; esac
    seen="$seen$d "
    path="$(via_of "$m") -> $d"
    via="$via"$'\n'"$d=$path"
    if ! [[ "$d" =~ $allowed ]]; then
      bad="${bad:+$bad$'\n'}import path outside the whitelist: $path"
    fi
    # kit.core is walked too, so a core module that reaches kit.ui.node still fails; only std is a leaf.
    case "$d" in std|std.*) ;; *) queue="$queue $d" ;; esac
  done
done
case "$seen" in *" kit.ui.node "*)
  bad="${bad:+$bad$'\n'}raster reaches the node table: $(via_of kit.ui.node)" ;;
esac

if [ -n "$bad" ]; then
  echo "L005 counterexample: raster imports outside the whitelist:" >&2
  echo "$bad" >&2
  exit 1
fi
n=$(grep -hcE '^[[:space:]]*import[[:space:]]' $files | paste -sd+ - | bc)
echo "L005 holds: $n raster import(s), all in the whitelist; none reaches kit.ui.node"
