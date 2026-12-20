#!/usr/bin/env bash
# what: test scripts/bundle-dev.sh on a stub binary: Info.plist keys, the executable, a copied locales/ dir, `codesign -v`.
#       Writes only under a temp dir. Exit 0 when all hold.
# use:  bash scripts/bundle-dev.test.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/in/locales"; printf '#!/bin/sh\nexit 0\n' >"$t/in/tool"; chmod +x "$t/in/tool"; echo 'a = b' >"$t/in/locales/en.ftl"
app=$(bash "$root/scripts/bundle-dev.sh" "$t/in/tool" --id com.example.test --name "Test App" --out "$t/out")
fail() { echo "FAIL: $1" >&2; exit 1; }
[[ "$app" == "$t/out/Test App.app" ]] || fail "path $app"
p="$app/Contents/Info.plist"
pl() { /usr/libexec/PlistBuddy -c "Print :$1" "$p"; }
[[ $(pl CFBundleIdentifier) == com.example.test ]] || fail CFBundleIdentifier
[[ $(pl CFBundleName) == "Test App" ]] || fail CFBundleName
[[ $(pl CFBundleExecutable) == tool ]] || fail CFBundleExecutable
[[ $(pl CFBundlePackageType) == APPL ]] || fail CFBundlePackageType
[[ $(pl NSHighResolutionCapable) == true ]] || fail NSHighResolutionCapable
[[ -n $(pl LSMinimumSystemVersion) ]] || fail LSMinimumSystemVersion
[[ -x "$app/Contents/MacOS/tool" ]] || fail executable
[[ -f "$app/Contents/MacOS/locales/en.ftl" ]] || fail locales
codesign -v "$app" 2>/dev/null || fail "codesign -v"
if bash "$root/scripts/bundle-dev.sh" "$t/in/tool" --out "$t/out" 2>/dev/null; then fail "missing --id accepted"; fi
echo "bundle-dev.test: ok"
