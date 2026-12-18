#!/usr/bin/env bash
# what: checks kit.platform's native backend (Bayān FFI, src/kit/platform/macos/appkit.byn) against the Swift stand-in host:
#       the same CoreText shaping, and the same snapshot pixels for each demo (plan 2026-12-11-004). macOS only.
#
#   BAYAN=<bayan with extern c> scripts/native-check.sh    # exit 0 = shaping and pixels match
#
# Shaping: tools/native/shape.byn against `lawh-bidi-caret --shape`, every number rounded to 4 places (the host's
# format), so the glyph ids, order, advances, offsets and clusters must be equal.
# Pixels: tools/native/pixel-parity.byn, whose header states the measured tolerance (glyph edges only). The Swift
# snapshot is in the display's colour space, so it is converted to sRGB with `sips` first. A snapshot one key
# apart must fail the same check, or the check proves nothing.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "native-check.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "native-check.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/native-check
mkdir -p "$dir" out/demo
log=$dir/build.log
: >"$log"
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "native-check: cannot build $1" >&2; exit 1; }; }
build tools/native/shape.byn "$dir/shape"
build tools/native/pixel-parity.byn "$dir/pixel-parity"
build tools/native/frames.byn "$dir/frames"
build tools/native/clipboard.byn "$dir/clipboard"
bash scripts/stamp-build.sh
build demo/bidi-caret/main.byn "$dir/bidi-caret"
build demo/window/main.byn "$dir/window"
bash scripts/stamp-build.sh --reset
xcrun swiftc -O -o out/demo/lawh-bidi-caret demo/bidi-caret/macos/main.swift >>"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "native-check: swiftc failed" >&2; exit 1; }
host=out/demo/lawh-bidi-caret

fail=0
round() { awk 'NR == 1 { print; next } { printf "%d %d %.4f %.4f %.4f %d\n", $1, $2, $3 + 0, $4 + 0, $5 + 0, $6 }'; }
cases=("20|1|مرحبا " "20|1| مرحبا" "20|0|abc " "20|0| abc" "20|1|مَ" "16|0|ab مر cd" "16|1|ab مر cd"
       "18|0|Hello مرحبا بالعالم world" "18|1|Hello مرحبا بالعالم world")
for c in "${cases[@]}"; do
  IFS='|' read -r size rtl text <<<"$c"
  native=$("$dir/shape" "$size" "$rtl" "$text" | round) || { echo "native-check: \`$text\` rtl=$rtl: shape failed" >&2; fail=1; continue; }
  swift=$("$host" --shape "$size" "$rtl" "$text" | round) || { echo "native-check: \`$text\` rtl=$rtl: host failed" >&2; fail=1; continue; }
  if [[ "$native" != "$swift" ]]; then
    echo "native-check: \`$text\` size $size rtl=$rtl shapes differently:" >&2
    diff <(echo "$swift") <(echo "$native") | head -6 >&2
    fail=1
  fi
done

# snap <name> <demo> <keys> [host args…]: native and Swift snapshots of one demo, converted to BMP for the comparer.
snap() {
  local name=$1 demo=$2 keys=$3; shift 3
  "$dir/$demo" --snapshot "$dir/$name-native.png" --keys "$keys" >/dev/null
  "$host" --program "$root/$dir/$demo" "$@" --snapshot "$dir/$name-swift.png" --keys "$keys" -- --stdio >/dev/null
  sips -m "/System/Library/ColorSync/Profiles/sRGB Profile.icc" "$dir/$name-swift.png" --out "$dir/$name-swift-srgb.png" >/dev/null
  sips -s format bmp "$dir/$name-native.png" --out "$dir/$name-native.bmp" >/dev/null
  sips -s format bmp "$dir/$name-swift-srgb.png" --out "$dir/$name-swift.bmp" >/dev/null
}
parity() { "$dir/pixel-parity" "$dir/$1-native.bmp" "$dir/$2-swift.bmp"; }

snap caret bidi-caret cmd-right,left,left
snap window window text:61,right --size 900x560
for n in caret window; do
  parity "$n" "$n" || { echo "native-check: $n snapshot differs from the Swift host's" >&2; fail=1; }
done
snap caret-moved bidi-caret cmd-right,left
if parity caret-moved caret >/dev/null; then
  echo "native-check: a snapshot one key apart passed the pixel check" >&2
  fail=1
fi
# Wrong colour on the glyph edges only: every pixel already over 3 from the Swift host's gets 60 more red.
python3 -I - "$dir/caret-native.bmp" "$dir/caret-swift.bmp" "$dir/tinted-native.bmp" <<'PY'
import struct, sys
a = bytearray(open(sys.argv[1], "rb").read()); b = open(sys.argv[2], "rb").read()
start = struct.unpack_from("<I", a, 10)[0]
for i in range(start, len(a) - 3, 4):
    if max(abs(a[i + k] - b[i + k]) for k in range(4)) > 3:
        a[i + 2] = min(255, a[i + 2] + 60) if a[i + 2] < 128 else a[i + 2] - 60
open(sys.argv[3], "wb").write(a)
PY
if "$dir/pixel-parity" "$dir/tinted-native.bmp" "$dir/caret-swift.bmp" >/dev/null; then
  echo "native-check: glyph edges in another colour passed the pixel check" >&2
  fail=1
fi

# A 0x0 frame must not panic; a frame presented with no draw must come out empty.
if "$dir/frames" "$dir/empty.png" "$dir/cleared.png" >/dev/null; then
  sips -s format bmp "$dir/cleared.png" --out "$dir/cleared.bmp" >/dev/null || { echo "native-check: cannot convert cleared.png" >&2; exit 1; }
  python3 -I - "$dir/cleared.bmp" <<'PY' || { echo "native-check: a frame with no draw kept the last frame's pixels" >&2; fail=1; }
import struct, sys
a = open(sys.argv[1], "rb").read()
sys.exit(1 if any(a[struct.unpack_from("<I", a, 10)[0]:]) else 0)
PY
else
  echo "native-check: the frames edge cases failed" >&2
  fail=1
fi

# 50 reads of a 4 MB private pasteboard through Platform.clipboard: the process's peak size may grow no more than the
# same 50 plain Bayān copies make it grow, plus 50 MB (each read leaves its NSString behind without an autorelease pool).
board="lawh-native-check-$$"
read -r _ grown < <("$dir/clipboard" "$board" | grep '^growth ') || true
read -r _ base < <("$dir/clipboard" "$board" baseline | grep '^growth ') || true
if [[ -z "${grown:-}" || -z "${base:-}" ]] || (( grown - base > 50 * 1024 * 1024 )); then
  echo "native-check: Platform.clipboard leaks: peak size grew ${grown:-?} bytes over 50 reads, a plain copy ${base:-?}" >&2
  fail=1
fi
# The tool releases its board at its end: a later read finds it empty.
read -r _ held < <("$dir/clipboard" "$board" peek | grep '^held ') || true
if [[ "${held:-?}" != 0 ]]; then
  echo "native-check: the pasteboard $board still holds ${held:-?} bytes after the clipboard tool ended" >&2
  fail=1
fi

[[ $fail == 0 ]] && echo "native-check: ${#cases[@]} shaping cases and 2 snapshots match the Swift host"
exit $fail
