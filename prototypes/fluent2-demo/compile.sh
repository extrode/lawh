#!/usr/bin/env bash
# Regenerate or check the demo's scoped sheet using the pinned Lawh compiler.
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=prototypes/fluent2-demo
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
bash scripts/style-compile.sh "$dir/fluent2.css" "$scratch/raw.byn" fluent2
# The prototype is an app package: its kit imports are qualified by the dependency name.
sed 's/^import kit\./import lawh.kit./' "$scratch/raw.byn" > "$scratch/fluent2-gen.byn"
if [[ ${1:-} == --check ]]; then
    cmp -s "$scratch/fluent2-gen.byn" "$dir/fluent2-gen.byn" || {
        echo 'fluent2-gen.byn is stale; run prototypes/fluent2-demo/compile.sh' >&2
        exit 1
    }
else
    cp "$scratch/fluent2-gen.byn" "$dir/fluent2-gen.byn"
fi
