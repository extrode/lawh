#!/usr/bin/env bash
# what: the 2026-12-20 visual pass: builds demo/dalil-parts and snapshots each scene off-screen (light mode, 2x) into
#       docs/assets/screens/2026-12-20/<scene>.png, for tools/visual-pass/2026-12-20.html. Run it as
#       `BAYAN=$B bash scripts/with-screen.sh --watching bash scripts/visual-pass.sh` while the owner works.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
bayan=${BAYAN:-$(bash scripts/install-bayan.sh 2>/dev/null)}
out=docs/assets/screens/2026-12-20
mkdir -p out/parts "$out"
"$bayan" build demo/dalil-parts/main.byn -o out/parts/parts >out/parts/build.log 2>&1 \
  || { tail -30 out/parts/build.log >&2; exit 1; }
drop="drag-enter:200x110@2f746d702f6e6f7465732e747874,drag-over:200x110"
shot() { # scene size [keys]
  local keys=${3:-wait:10}
  perl -e 'alarm shift; exec @ARGV' 30 out/parts/parts --scene "$1" --size "$2" --offscreen --keys "$keys" \
    --snapshot "$out/$1.png" -AppleInterfaceStyle Light >/dev/null || echo "visual-pass: $1 failed" >&2
}
for s in grid grid-rtl tree tree-rtl looks looks-rtl; do shot "$s" 700x240; done
shot menu 520x320; shot menu-rtl 520x320; shot palette 640x360
shot text 640x260; shot text-rtl 640x260
shot image 520x300
shot split-shown 560x200; shot split-collapsed 560x200
shot drop-row 700x240 "$drop"; shot drop-grid 700x240 "$drop"
ls -1 "$out"
