#!/usr/bin/env bash
# what: tests cut.sh on a temp copy (CHANGELOG, package.byn, README, the release scripts): the Unreleased body moves
#       under `## [X.Y.Z] — today`, the version is set in both places, and the refusals leave the files unchanged.
# use:  bash scripts/release/cut.test.sh
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
mkdir -p "$t/scripts/release" "$t/src/kit/version"
cp "$root"/scripts/release/{cut,version}.sh "$t/scripts/release/"
cp "$root/package.byn" "$root/README.md" "$t/"
cp "$root/src/kit/version/version.byn" "$t/src/kit/version/"
grep -q '^    version: "[0-9.]*-dev",' "$t/package.byn" || fail "dev tree is not X.Y.Z-dev"
cat > "$t/CHANGELOG.md" <<'MD'
# Changelog

## [Unreleased]

### Added

- a thing

## [0.1.0] — 2026-12-18

- first
MD
today=$(date +%F)
cut() { bash "$t/scripts/release/cut.sh" "$@"; }

cut 0.2.0 >/dev/null
expected=$(printf '# Changelog\n\n## [Unreleased]\n\n## [0.2.0] — %s\n\n### Added\n\n- a thing\n\n## [0.1.0] — 2026-12-18\n\n- first' "$today")
[[ $(cat "$t/CHANGELOG.md") == "$expected" ]] || fail "CHANGELOG after cut:"$'\n'"$(cat "$t/CHANGELOG.md")"
grep -q '^    version: "0.2.0",' "$t/package.byn" || fail "package.byn version not set"
grep -q 'The version in this tree is 0.2.0,' "$t/README.md" || fail "README version not set"
grep -q 'static string version() => "0.2.0"' "$t/src/kit/version/version.byn" || fail "version.byn not set (-dev not stripped)"

snap=$(cat "$t/CHANGELOG.md" "$t/package.byn")
! cut 0.3.0 2>/dev/null || fail "cut accepted an empty Unreleased"
! cut 0.2.0 2>/dev/null || fail "cut accepted an existing section"
! cut 1.0 2>/dev/null || fail "cut accepted a bad version"
[[ $(cat "$t/CHANGELOG.md" "$t/package.byn") == "$snap" ]] || fail "a refusal changed files"
echo "cut.test: ok"
