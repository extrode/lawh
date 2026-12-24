#!/usr/bin/env bash
# what: build imeprobe.swift as a minimal LSUIElement app bundle, $R/bench/bin/imeprobe.app, so `open` starts it
#       outside the terminal's process tree (selecting an input source from a terminal child brought the terminal forward).
# use:  imeprobe-app.sh
# Enable the input method (…Kotoeri.RomajiTyping) before selecting its mode (….Japanese), and read the source back
# after: keys posted from a terminal child left it at U.S. Keys and AX reads stay on the terminal (Accessibility grant).
set -euo pipefail
R="${R:-$HOME/Developer/extrode.com/research/editors}"; app="$R/bench/bin/imeprobe.app"
rm -rf "$app"; mkdir -p "$app/Contents/MacOS"
swiftc -O "$(dirname "$0")/imeprobe.swift" -o "$app/Contents/MacOS/imeprobe"
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.extrode.research.imeprobe</string>
<key>CFBundleName</key><string>imeprobe</string><key>CFBundleExecutable</key><string>imeprobe</string>
<key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/>
</dict></plist>
P
codesign -s - --force "$app" >/dev/null 2>&1 || true
echo "$app"
