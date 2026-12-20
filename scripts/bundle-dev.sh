#!/usr/bin/env bash
# what: wrap a built binary in a minimal, ad-hoc signed macOS app bundle so APIs that need a bundle id (user
#       notifications) work from a dev build. Writes <out>/<Name>.app: Contents/MacOS/<binary>, Contents/Info.plist,
#       and a locales/ dir beside the binary when one sits beside the input binary. Prints the .app path.
#       Stopgap until `bayan bundle --dev`.
# use:  bash scripts/bundle-dev.sh <binary> --id <bundle.id> [--name <Name>] [--out dist/dev/]
#       Name defaults to the binary's file name. Then: bash scripts/with-screen.sh --watching open -g <app>
set -euo pipefail
[[ "$(uname)" == Darwin ]] || { echo "bundle-dev.sh: macOS only" >&2; exit 2; }
usage() { echo "use: bundle-dev.sh <binary> --id <bundle.id> [--name <Name>] [--out dist/dev/]" >&2; exit 2; }
bin="" id="" name="" out="dist/dev"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --id) [[ $# -ge 2 ]] || usage; id=$2; shift 2 ;;
    --name) [[ $# -ge 2 ]] || usage; name=$2; shift 2 ;;
    --out) [[ $# -ge 2 ]] || usage; out=$2; shift 2 ;;
    -*) usage ;;
    *) [[ -z "$bin" ]] || usage; bin=$1; shift ;;
  esac
done
[[ -n "$bin" && -n "$id" ]] || usage
[[ -f "$bin" && -x "$bin" ]] || { echo "bundle-dev.sh: $bin is not an executable file" >&2; exit 2; }
[[ "$id" =~ ^[A-Za-z0-9.-]+$ ]] || { echo "bundle-dev.sh: bad bundle id $id" >&2; exit 2; }
exe=$(basename "$bin")
[[ -n "$name" ]] || name=$exe
app="$out/$name.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$bin" "$app/Contents/MacOS/$exe"
# Beside the binary, as the gallery's release package lays it out (scripts/release/package.sh).
if [[ -d "$(dirname "$bin")/locales" ]]; then cp -R "$(dirname "$bin")/locales" "$app/Contents/MacOS/locales"; fi
esc() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }
cat >"$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>$(esc "$id")</string>
  <key>CFBundleName</key><string>$(esc "$name")</string>
  <key>CFBundleExecutable</key><string>$(esc "$exe")</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleShortVersionString</key><string>0.0.0-dev</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF
plutil -lint "$app/Contents/Info.plist" >/dev/null
codesign --force --deep -s - "$app" >/dev/null 2>&1
echo "$app"
