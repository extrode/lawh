#!/usr/bin/env bash
# what: spec 014 A6, the native half: replays a gallery fuzz line (the `replay:` tests/ui-fuzz.test.byn prints; by
#       default its planted failure's, the Wrap box ticked while the window shows Arabic) as a driven window
#       (`--ui-script`) and as a snapshot (`--keys`), as ui-check-macos.sh does: the two event logs must be equal and
#       the two PNGs byte-equal, so the real window reached the frame the headless run failed on. Refuses to run while
#       the display sleeps or the screen is locked (exit 2), as driver-accept-macos.sh does. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/ui-fuzz-replay-macos.sh [line]     # exit 0 = the window agrees
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "ui-fuzz-replay-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "ui-fuzz-replay-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }
line=${1:-click:444x296,cmd-2,end}
screen=$(osascript -l JavaScript -e 'ObjC.import("CoreGraphics");
  const s = ObjC.deepUnwrap(ObjC.castRefToObject($.CGSessionCopyCurrentDictionary())) || {};
  `${$.CGDisplayIsAsleep($.CGMainDisplayID())} ${s.CGSSessionScreenIsLocked ? 1 : 0}`' 2>/dev/null || echo "? ?")
case $screen in
  "0 0") ;;
  "1 "*) echo "ui-fuzz-replay-macos.sh: the display is asleep; wake it and rerun" >&2; exit 2 ;;
  *" 1") echo "ui-fuzz-replay-macos.sh: the screen is locked; unlock it and rerun" >&2; exit 2 ;;
  *) echo "ui-fuzz-replay-macos.sh: cannot read the display state ($screen); running anyway" >&2 ;;
esac

dir=tmp/ui-fuzz-replay
mkdir -p "$dir"
bash scripts/stamp-build.sh
"$bayan" build demo/gallery/main.byn -o "$dir/gallery" >"$dir/build.log" 2>&1 \
  || { bash scripts/stamp-build.sh --reset; tail -30 "$dir/build.log" >&2; echo "ui-fuzz-replay: cannot build demo/gallery/main.byn" >&2; exit 1; }
bash scripts/stamp-build.sh --reset
for how in window snap; do
  flag=--keys
  [[ $how == window ]] && flag=--ui-script
  rm -f "$dir/$how.png"
  perl -e 'alarm shift; exec @ARGV' 60 "$dir/gallery" --size 900x640 "$flag" "$line" --snapshot "$root/$dir/$how.png" \
    --log-events >"$dir/$how.out" 2>&1 || { tail -5 "$dir/$how.out" >&2; echo "ui-fuzz-replay: the $how run failed" >&2; exit 1; }
  # A driven window reports `focus in` once on its own (ui-check-macos.sh's `events`); the snapshot has no window.
  # Its key lines carry the key's `code`; a script's don't.
  grep '^event ' "$dir/$how.out" | sed -E 's/^(event key .*) code [0-9]+$/\1/' | awk -v w="$how" 'w == "window" && !d && $0 == "event focus in" { d = 1; next } { print }' \
    >"$dir/$how.log" || true
done
diff -q "$dir/snap.log" "$dir/window.log" >/dev/null \
  || { diff "$dir/snap.log" "$dir/window.log" | head -8 >&2; echo "ui-fuzz-replay: the window got other events" >&2; exit 1; }
cmp -s "$dir/snap.png" "$dir/window.png" \
  || { echo "ui-fuzz-replay: the window's last frame differs from the snapshot's ($dir/*.png)" >&2; exit 1; }
echo "ui-fuzz-replay: the window replayed $line to the snapshot's frame ($dir/window.png)"
