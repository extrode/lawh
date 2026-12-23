#!/usr/bin/env bash
# what: live resize on a real window, the owner's gesture: the gallery (demo/gallery/main.byn, 900x640, --log-events)
#       gets its bottom-right corner dragged with the real pointer, button held (scripts/ax/axprobe.swift `drag`: a
#       mouse-down at the corner, 30 drags of 20 ms through 3 offsets, a `screencapture -l` at each while still
#       held, then the mouse-up). Each mid-drag capture must be the grown window with its content reflowed to the new
#       size: the status bar's right end at the new bottom-right corner, and the content's background at the new right
#       edge, as in the capture before the drag. A frame that stays at the old size (AppKit's own resize loop running
#       inside `sendEvent:` until the button is up) shows the window's white there and fails. Frame times: each size
#       the drag set is logged by the window as `live <w>x<h> <µs>` (the drag event to its frame shown); their median
#       must be under 16 ms. Then four fast drags (scripts/ax/fling.swift, see below) on a window drawing 30 ms per
#       frame: no recorded frame may show the window grown ahead of its contents, and the window stops at the screen's
#       edge. macOS only.
#
#   BAYAN=<bayan> scripts/driver-resize-macos.sh                # 0 = reflows, 1 = a check failed, 2 = cannot run
#   LAWH_GALLERY=<built gallery> scripts/driver-resize-macos.sh  # check that binary instead of building one
#
# Needs an awake, unlocked screen (run it under `caffeinate -dimsu`) and Accessibility and Screen Recording permission
# for the terminal. It moves the real pointer and holds its button for about 2 s, then puts the pointer back; the
# window comes to the front for that time. Only the process it starts is stopped, by pid.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-resize-macos.sh: macOS only" >&2; exit 2; }
# with-screen.sh --watching promises the owner's pointer stays his; it cannot see a script another one runs.
[[ -z "${LAWH_OFFSCREEN:-}" ]] || { echo "driver-resize-macos.sh: it moves the real pointer: not in an off-screen run" >&2; exit 2; }
screen=$(osascript -l JavaScript -e 'ObjC.import("CoreGraphics");$.CGDisplayIsAsleep($.CGMainDisplayID())+" "+Number((ObjC.deepUnwrap(ObjC.castRefToObject($.CGSessionCopyCurrentDictionary()))||{}).CGSSessionScreenIsLocked||0)')
[[ "$screen" == "0 0" ]] || { echo "driver-resize-macos.sh: the display is asleep or the screen locked ($screen); run under caffeinate -dimsu, unlocked" >&2; exit 2; }

dir=tmp/driver-resize
mkdir -p "$dir"
rm -f "$dir"/drag-*.png "$dir/app.out"
log=$dir/build.log
: >"$log"
app=${LAWH_GALLERY:-}
if [[ -z "$app" ]]; then
  bayan=${BAYAN:-$(command -v bayan || true)}
  [[ -n "$bayan" ]] || { echo "driver-resize-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }
  bash scripts/stamp-build.sh
  "$bayan" build demo/gallery/main.byn -o "$dir/gallery" >>"$log" 2>&1 || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "driver-resize: cannot build the gallery" >&2; exit 1; }
  bash scripts/stamp-build.sh --reset
  app=$dir/gallery
fi
swiftc -O scripts/ax/axprobe.swift -o "$dir/axprobe" >>"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "driver-resize: cannot build scripts/ax/axprobe.swift" >&2; exit 1; }
probe=$dir/axprobe
rc=0
"$probe" check || rc=$?
case $rc in
  0) ;;
  3) echo "driver-resize: the terminal has no Accessibility permission" >&2; exit 2 ;;
  4) echo "driver-resize: the terminal has no Screen Recording permission: the window cannot be captured" >&2; exit 2 ;;
  *) exit 2 ;;
esac

pid=""
stop() { [[ -n "$pid" ]] && { kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; }; pid=""; }
trap stop EXIT
trap 'exit 130' INT TERM

"$app" --locales src/demos/gallery/locales --size 900x640 --log-events >"$dir/app.out" 2>&1 &
pid=$!
read -r id frame < <("$probe" window "$pid")
w0=${frame%x*} h0=${frame#*x}
screencapture -x -o -l"$id" "$dir/drag-0.png"
offsets=(80,60 160,120 240,180)
drc=0
"$probe" drag "$pid" "$root/$dir/drag" "${offsets[@]}" >"$dir/drag.txt" || drc=$?
[[ $drc == 0 ]] || { echo "driver-resize: no drag (axprobe exit $drc): the window's corner is covered or the drag would reach the Dock" >&2; exit 2; }
# Quit through the close button, so the window's log is written out.
"$probe" close "$pid" || true
for _ in $(seq 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
stop

fail=0
s=$(( $(sips -g pixelWidth "$dir/drag-0.png" | awk '/pixelWidth/ {print $2}') / w0 ))
# Points from the bottom-right corner: in the status bar, left of the window's rounded corner; and on the content's
# background, right of the scroll bar, halfway down the old height.
bar=$("$probe" pixel "$dir/drag-0.png" $((80 * s)) $((8 * s)))
side=$("$probe" pixel "$dir/drag-0.png" $((6 * s)) $((h0 / 2 * s)))
near() { # two `r g b` within 6 per channel
  local a b
  read -r -a a <<<"$1"; read -r -a b <<<"$2"
  for k in 0 1 2; do (( ${a[k]} - ${b[k]} <= 6 && ${b[k]} - ${a[k]} <= 6 )) || return 1; done
}
n=0
for o in "${offsets[@]}"; do
  n=$((n + 1))
  png=$dir/drag-$n.png
  [[ -f $png ]] || { echo "driver-resize: no capture $n" >&2; fail=1; continue; }
  want=$(( (w0 + ${o%,*}) * s ))
  got=$(sips -g pixelWidth "$png" | awk '/pixelWidth/ {print $2}')
  (( got >= want - 2 * s && got <= want + 2 * s )) || { echo "driver-resize: capture $n ($png) is $got px wide, expected about $want: the window did not follow the drag" >&2; fail=1; continue; }
  b=$("$probe" pixel "$png" $((80 * s)) $((8 * s)))
  r=$("$probe" pixel "$png" $((6 * s)) $((h0 / 2 * s)))
  near "$b" "$bar" || { echo "driver-resize: capture $n ($png), dragged by $o while held: the bottom-right is $b, not the status bar's $bar: the content did not reflow to the new size" >&2; fail=1; }
  near "$r" "$side" || { echo "driver-resize: capture $n ($png), dragged by $o while held: the right edge is $r, not the content's $side: the content did not reflow to the new size" >&2; fail=1; }
done

# Frame times: one `live` line per size the drag set and the window drew.
grep '^live ' "$dir/app.out" | awk '{print $3}' | sort -n >"$dir/frame-us.txt" || true
frames=$(wc -l <"$dir/frame-us.txt" | tr -d ' ')
if (( frames < 3 )); then
  echo "driver-resize: $frames frames drawn during the drag ($dir/app.out), expected one per size" >&2
  fail=1
else
  median=$(awk -v n="$frames" 'NR == int((n + 1) / 2) {print}' "$dir/frame-us.txt")
  max=$(tail -1 "$dir/frame-us.txt")
  echo "driver-resize: $frames frames during the drag, drag event to frame shown: median ${median} µs, max ${max} µs"
  (( median < 16000 )) || { echo "driver-resize: median frame time ${median} µs is over 16 ms" >&2; fail=1; }
fi

[[ $fail == 0 ]] && echo "driver-resize: ${#offsets[@]} captures taken mid-drag, button held, show the content reflowed to the new size"

# Fast drags, the owner's fling (scripts/ax/fling.swift): 600 pt in 100 ms, a fling that stops dead, back and forth
# fast, and fast past the screen's right edge, each on a fresh window, recorded on the screen at the display's rate.
# The window paints its undrawn area magenta (LAWH_UNDRAWN) and takes 30 ms per frame (LAWH_SLOW_FRAME, a slow layout
# like Midad's on a 10 MB file). A recorded frame with magenta in it is the window grown ahead of its contents, a lag
# frame: there must be none. The edge drag must stop at the screen's edge, as AppKit's does.
swiftc -O scripts/ax/fling.swift -o "$dir/fling" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-resize: cannot build scripts/ax/fling.swift" >&2; exit 1; }
for g in fast stop shake edge; do
  LAWH_UNDRAWN=1 LAWH_SLOW_FRAME=1 "$app" --locales src/demos/gallery/locales --size 900x640 --log-events >"$dir/fling-$g.out" 2>&1 &
  pid=$!
  "$probe" window "$pid" >/dev/null
  frc=0
  FLING_STALE=magenta "$dir/fling" "$pid" "$g" "$root/$dir/fling-$g" >"$dir/fling-$g.json" || frc=$?
  "$probe" close "$pid" || true
  for _ in $(seq 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  stop
  [[ $frc == 0 ]] || { echo "driver-resize: no fast drag $g (fling exit $frc)" >&2; exit 2; }
  lag=$(grep -o '"lag_frames":[0-9]*' "$dir/fling-$g.json" | cut -d: -f2)
  stale=$(grep -o '"max_stale_pt":[0-9]*' "$dir/fling-$g.json" | cut -d: -f2)
  past=$(grep -o '"past_screen_pt":[0-9]*' "$dir/fling-$g.json" | cut -d: -f2)
  dropped=$(grep -o '"dropped":[0-9]*' "$dir/fling-$g.json" | cut -d: -f2)
  echo "driver-resize: fast drag $g: $lag lag frames (widest undrawn strip $stale pt), $dropped display frames with no new picture, $past pt past the screen"
  (( lag == 0 )) || { echo "driver-resize: fast drag $g showed $lag frames with the window grown ahead of its contents ($dir/fling-$g-kymo.png)" >&2; fail=1; }
  (( past == 0 )) || { echo "driver-resize: fast drag $g grew the window $past pt past the screen's edge" >&2; fail=1; }
done
exit $fail
