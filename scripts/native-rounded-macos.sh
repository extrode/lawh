#!/usr/bin/env bash
# what: spec 011 T10 native rounded corners: builds driver/rounded (one fillRoundedRect through the AppKit host: a
#       48 by 48 point box at (8, 8), radius 16, a 4 point red ring, blue inside, on white), runs it to a PNG and
#       checks three points: just inside the box's corner square, outside the arc, is white (the corner is round,
#       not square); the middle of the top edge is red (the ring); the centre is blue (the inside). Points scale by
#       the PNG's width over 64. Needs an unlocked screen. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/native-rounded-macos.sh        # exit 0 = every point holds
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "native-rounded-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "native-rounded-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

[[ -e driver/rounded/kit ]] || ln -s ../../src/kit driver/rounded/kit
dir=tmp/native-rounded
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/rounded/main.byn -o "$dir/rounded" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "native-rounded: cannot build" >&2; exit 1; }
rm -f "$dir/rounded.png" "$dir/rounded.bmp"
"$dir/rounded" "$dir/rounded.png" >"$dir/run.out" 2>&1 || { tail -5 "$dir/run.out" >&2; echo "native-rounded: the run failed" >&2; exit 1; }
[[ -s "$dir/rounded.png" ]] || { echo "native-rounded: no PNG written" >&2; exit 1; }
sips -s format bmp "$dir/rounded.png" --out "$dir/rounded.bmp" >/dev/null
python3 -I -c '
import struct, sys
b = open(sys.argv[1], "rb").read()
off, = struct.unpack_from("<I", b, 10)
w, h, _, bpp = struct.unpack_from("<iiHH", b, 18)
step = bpp // 8
stride = (w * step + 3) & ~3
top_down = h < 0
h = abs(h)
scale = w / 64.0
def rgb(x, y):
    px, py = int(x * scale), int(y * scale)
    row = py if top_down else h - 1 - py
    i = off + row * stride + px * step
    return (b[i + 2], b[i + 1], b[i])
def near(c, want):
    return all(abs(a - e) <= 24 for a, e in zip(c, want))
fail = 0
for name, x, y, want in (("corner", 9.5, 9.5, (255, 255, 255)), ("ring", 32.5, 10.0, (255, 0, 0)),
                         ("inside", 32.5, 32.5, (0, 0, 255))):
    c = rgb(x, y)
    if near(c, want):
        print("PASS %s: %s" % (name, c))
    else:
        print("FAIL %s: %s, want %s" % (name, c, want))
        fail = 1
sys.exit(fail)
' "$dir/rounded.bmp"
