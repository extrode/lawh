#!/usr/bin/env bash
# Capture the live mixed window in both appearances and verify its pixels without taking the screen.
set -euo pipefail
bin=${1:?usage: check.sh /path/to/fluent2-demo /path/to/evidence}
out=${2:?usage: check.sh /path/to/fluent2-demo /path/to/evidence}
mkdir -p "$out"
export LAWH_OFFSCREEN=1
"$bin" --capture "$out/light.png"
"$bin" --dark --capture "$out/dark.png"
python3 - "$out" <<'PY'
from collections import Counter
from pathlib import Path
import sys

from PIL import Image

out = Path(sys.argv[1])
for mode, tokens in {
    'light': ('F3F3F3', 'FFFFFF', '0F6CBD', '868686', 'C42B2B'),
    'dark': ('202020', '2B2B2B', '479EF5', '9A9A9A', 'F1707B'),
}.items():
    path = out / f'{mode}.png'
    with Image.open(path) as png:
        assert png.format == 'PNG', path
        image = png.convert('RGB')
    width, height = image.size
    assert width >= 1000 and height >= 650, (path, image.size)

    # Normalize the sample regions so the same checks work at 1x or Retina scale.
    def colors(left, top, right, bottom):
        region = image.crop((round(width * left), round(height * top),
                             round(width * right), round(height * bottom)))
        return Counter({color: count for count, color in region.getcolors(region.width * region.height)})

    stock = colors(.03, .17, .32, .96)
    fluent = colors(.35, .17, .65, .96)
    fields = colors(.44, .51, .62, .64)
    native = colors(.77, .18, .94, .93)
    canvas, card, brand, bottom, danger = (tuple(bytes.fromhex(token)) for token in tokens)
    assert fluent[canvas] > 2_000 and fluent[card] > 10_000, f'{mode}: missing Fluent surface levels'
    assert fluent[brand] > 500 and stock[brand] < fluent[brand] / 10, f'{mode}: brand missing or leaks into Lawh'
    assert fields[bottom] > 80, f'{mode}: missing input bottom accent'
    assert fluent[danger] > 30, f'{mode}: missing destructive foreground'
    assert len(stock) > 100 and len(native) > 100, f'{mode}: empty Lawh or AppKit region'
    assert sum(native.values()) - native.most_common(1)[0][1] > 2_000, f'{mode}: missing AppKit controls'
    print(f'{mode}: verified three distinct regions in {width}×{height} PNG')
PY
