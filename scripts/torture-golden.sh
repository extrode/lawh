#!/usr/bin/env bash
# what: spec 008 R4 (T12) native goldens: one picture per script area, the area's `line` corpus text as Lawh lays it
#       out on the native backend (tools/native/torture-golden.byn: CoreText shaping, system font, 24 pt, box 320 pt,
#       at the main display's backing scale). Each is checked against testdata/golden/native/torture/<area>.png with
#       tools/native/pixel-parity.byn's measured tolerance; --write rewrites the goldens first. macOS only: elsewhere
#       it says so and exits 0. Writes only under tmp/ (and testdata/golden/native/torture/ with --write). Exit 1 on a miss.
# use:  BAYAN=<bayan> bash scripts/torture-golden.sh [--write]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "torture-golden: macOS only (native backend); skipped"; exit 0; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "torture-golden: set BAYAN to a bayan with extern c" >&2; exit 2; }
write=0
[[ "${1:-}" == "--write" ]] && write=1

dir=tmp/torture-golden
mkdir -p "$dir" testdata/golden/native/torture
log=$dir/build.log
: >"$log"
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "torture-golden: cannot build $1" >&2; exit 1; }; }
build tools/native/torture-golden.byn "$dir/golden"
build tools/native/pixel-parity.byn "$dir/pixel-parity"
bmp() { sips -s format bmp "$1" --out "$2" >/dev/null || { echo "torture-golden: cannot convert $1" >&2; exit 1; }; }

areas=(arabic cjk emoji hangul hebrew indic latin-marks mixed myanmar thai tibetan)
fail=0
for area in "${areas[@]}"; do
  "$dir/golden" "testdata/torture/corpus/$area/line.txt" "$dir/$area.png" >/dev/null \
    || { echo "torture-golden: $area: cannot draw" >&2; fail=1; continue; }
  [[ $write == 1 ]] && cp "$dir/$area.png" "testdata/golden/native/torture/$area.png"
  golden=testdata/golden/native/torture/$area.png
  [[ -f "$golden" ]] || { echo "torture-golden: $area: no golden $golden (run with --write)" >&2; fail=1; continue; }
  bmp "$dir/$area.png" "$dir/$area.bmp"
  bmp "$golden" "$dir/$area-golden.bmp"
  "$dir/pixel-parity" "$dir/$area.bmp" "$dir/$area-golden.bmp" >"$dir/$area-parity.txt" \
    || { echo "torture-golden: $area: the picture differs from $golden" >&2; cat "$dir/$area-parity.txt" >&2; fail=1; }
done
[[ $fail == 0 ]] || exit 1
echo "torture-golden: ${#areas[@]} areas match testdata/golden/native/torture/"
