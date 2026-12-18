#!/usr/bin/env bash
# what: cut the per-control pictures in site/assets/controls/ out of the gallery screenshot
#       (docs/assets/screens/gallery-en.png, 1800x1280). Run after that screenshot is refreshed. macOS only (sips).
# use:  bash scripts/site-crops.sh
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname)" == Darwin ]] || { echo "site-crops.sh: macOS only (sips)" >&2; exit 2; }
src=docs/assets/screens/gallery-en.png
out=site/assets/controls
mkdir -p "$out"
# name  y  x  height  width   (pixels in $src)
while read -r name y x h w; do
  sips -c "$h" "$w" --cropOffset "$y" "$x" "$src" --out "$out/$name.png" >/dev/null
done <<'EOF'
label        140 0   60  1180
text-field   190 0   76  1780
text-area    262 0   156 1780
button       500 0   82  260
checkbox     576 0   60  300
pictures     780 0   96  280
list         950 0   280 1780
status-bar   1234 0  44  1000
EOF
echo "site-crops.sh: $(ls "$out" | wc -l | tr -d ' ') pictures in $out"
