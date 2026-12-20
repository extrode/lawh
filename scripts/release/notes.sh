#!/usr/bin/env bash
# what: prints release X.Y.Z's GitHub notes: a short header (what Lawh is, how to pin vX.Y.Z, the Bayān it needs, the
#       assets) and CHANGELOG.md's [X.Y.Z] section. Reads the tag's files when vX.Y.Z exists, else the working tree.
# use:  bash scripts/release/notes.sh X.Y.Z > dist/notes.md
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
die() { echo "notes: $*" >&2; exit 1; }

v=${1:?usage: notes.sh X.Y.Z}
file() { if git rev-parse -q --verify "refs/tags/v$v" >/dev/null; then git show "v$v:$1"; else cat "$1"; fi; }
section=$(file CHANGELOG.md | awk -v h="## [$v]" 'index($0, h) == 1 {on=1; next} on && /^## \[/ {exit} on')
[[ -n ${section//[[:space:]]/} ]] || die "CHANGELOG.md has no [$v] section"
bayan=$(file scripts/install-bayan.sh | sed -nE 's/^ver=([0-9.]+)$/\1/p')
preview=""; [[ $v == 0.* ]] && preview=" A 0.x release: the API can still change."

cat <<MD
Lawh $v, a UI kit for Bayān programs: native macOS windows, right-to-left text, localization and a headless test
kit.$preview Built and tested on **Bayān $bayan**.

Use it: clone the tag beside your app and pin it in your \`package.byn\`:

\`\`\`
git clone --branch v$v https://github.com/extrode/lawh ../lawh
\`\`\`

\`\`\`csharp
deps: [Dep { name: "local/lawh", path: "../lawh", rev: "v$v" }],
\`\`\`

Assets: the source and docs, and the controls gallery for macOS arm64 (extract, then \`./run.sh\`). Check them
against \`SHA256SUMS\`.

---

MD
printf '%s\n' "$section" | sed '/./,$!d'
