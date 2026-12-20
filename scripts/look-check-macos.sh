#!/usr/bin/env bash
# what: real-window checks of driver/look from outside the process (docs/architecture/004-ui-testing.md, "Outside
#       the window"), so VoiceOver focus and live resize need no hand check. macOS only.
#       Tab walk: a plain window of driver/look gets Tabs posted to its pid only; after each, the probe
#       (scripts/ax/axprobe.swift) reads the app's focused element, AXRole and AXTitle or AXDescription, as VoiceOver
#       does. The walk must equal scripts/ax/look-tab-walk.txt; the disabled "Off" button is never in it.
#       Resize: a driven window (`--ui-script`) is resized larger, smaller, below the controls' size, and through 10
#       sizes in a row; once settled, `screencapture -l<window id>` of it, content view only, must match the
#       `--keys --snapshot` of the same script within pixel-parity's tolerance: same layout, not stretched.
#       Pointer: a driven window gets plain mouse moves posted to its pid (over a button, empty space, the field's
#       text, the title bar, the field, the area's text, the title bar); the shapes it set, its `pointer` lines under
#       --log-events, must be arrow arrow text arrow text text arrow.
#       Checkbox: the ticked Wrap checkbox of the unresized window's capture matches its snapshot (pixel-parity), and
#       the snapshot's box at half scale matches the committed testdata/golden/look/checkbox-light.png (pixel-parity).
#       Focus: driven windows lose the keyboard (`focus:out`) and get it back (`focus:in`); their own last frames
#       (--snapshot) must show no focus ring and no caret while out, and both again once in.
#       Then scripts/driver-look-macos.sh (spec 011 T7).
#       --live-drag (off by default; it moves the real pointer and holds its button): drags a plain window's
#       bottom-right corner through 3 sizes; each capture taken mid drag keeps the controls top left, unstretched.
#
#   BAYAN=<bayan with extern c> scripts/look-check-macos.sh [--live-drag]   # 0 = all hold, 1 = a check failed, 2 = cannot run
# watching-global: --live-drag
#
# Needs an unlocked screen, and Accessibility and Screen Recording permission for the terminal; without them it exits
# 2 and says which. The Tab walk's window is a plain one: it comes to the front for its few seconds, and typing then
# goes to it. Only the processes it starts are stopped, by pid; each window is closed on exit.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "look-check-macos.sh: macOS only" >&2; exit 2; }
locked=$(python3 -I -c "import Quartz; print(Quartz.CGSessionCopyCurrentDictionary().get('CGSSessionScreenIsLocked'))")
[[ $locked == True || $locked == 1 ]] && { echo "look-check-macos.sh: screen is locked" >&2; exit 2; }
drag=0
[[ ${1:-} == --live-drag ]] && drag=1
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "look-check-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/look-check
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
pids=()
stop() { # every process this script started, by pid; their windows close with them
  local p
  for p in ${pids[@]+"${pids[@]}"}; do kill "$p" 2>/dev/null || true; done
  for p in ${pids[@]+"${pids[@]}"}; do wait "$p" 2>/dev/null || true; done
  pids=()
}
trap stop EXIT
trap 'exit 130' INT TERM
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "look-check: cannot build $1" >&2; exit 1; }; }
build driver/look/main.byn "$dir/look"
build tools/native/pixel-parity.byn "$dir/pixel-parity"
swiftc -O scripts/ax/axprobe.swift -o "$dir/axprobe" >>"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "look-check: cannot build scripts/ax/axprobe.swift" >&2; exit 1; }
probe=$dir/axprobe
rc=0
"$probe" check || rc=$?
case $rc in
  0) ;;
  3) echo "look-check: the terminal has no Accessibility permission: the focus cannot be read" >&2; exit 2 ;;
  4) echo "look-check: the terminal has no Screen Recording permission: the window cannot be captured" >&2; exit 2 ;;
  *) exit 2 ;;
esac

fail=0

# Tab walk. The plain window takes the keyboard, so posted Tabs reach it (a driven window is never key).
expected=scripts/ax/look-tab-walk.txt
steps=$(wc -l <"$expected" | tr -d ' ')
"$dir/look" --size 720x560 >"$dir/walk-app.out" 2>&1 &
pids+=($!)
"$probe" window "${pids[0]}" >/dev/null
"$probe" tabs "${pids[0]}" "$steps" >"$dir/walk.txt" || fail=1
stop
i=0
while IFS= read -r want; do
  i=$((i + 1))
  got=$(sed -n "${i}p" "$dir/walk.txt")
  if [[ "$got" != "$want" ]]; then
    echo "look-check: tab walk step $i: focus is \`${got:-nothing}\`, expected \`$want\` ($expected)" >&2
    fail=1
    break
  fi
done <"$expected"
grep -q '|Off$' "$dir/walk.txt" && { echo "look-check: tab walk: the disabled button Off took the focus" >&2; fail=1; }

# Pointer. Points from the window frame's top left; the title bar is 32 points, so content y + 32. The window is a
# driven one: it drops the real pointer's moves, which carry the window, and takes these posted to its pid, which
# have none, as moves over it (appkit.byn, mouseEvent). It closes when its script's wait ends, so its log is written
# out. One shape per move.
"$dir/look" --size 720x560 --log-events --ui-script wait:8000 >"$dir/pointer.out" 2>&1 &
pids+=($!)
"$probe" move "${pids[0]}" 45,112 620,72 40,198 200,10 40,198 180,179 300,10 >/dev/null
for _ in $(seq 150); do kill -0 "${pids[0]}" 2>/dev/null || break; sleep 0.1; done
stop
shapes=$(grep '^pointer ' "$dir/pointer.out" | cut -d' ' -f2 | tr '\n' ' ')
want="arrow arrow text arrow text text arrow "
[[ "$shapes" == "$want" ]] || { echo "look-check: pointer: the shapes set were \`${shapes% }\`, expected \`${want% }\` ($dir/pointer.out)" >&2; fail=1; }

# Resize. name|script; each window starts at 720x560 and its script ends with a wait to be captured in.
rapid=""
for s in 760x600 680x520 800x640 640x480 840x680 600x440 880x720 560x400 920x760 700x540; do rapid+="resize:$s,"; done
cases=(
  "larger|resize:1000x720"
  "smaller|resize:560x420"
  "below|resize:200x150"
  "rapid|${rapid%,}"
  "still|resize:720x560"
)
for c in "${cases[@]}"; do
  IFS='|' read -r name script <<<"$c"
  size=${script##*resize:}
  w=${size%x*} h=${size#*x}
  rm -f "$dir/$name-"*.png "$dir/$name-"*.bmp
  "$dir/look" --size 720x560 --ui-script "$script,wait:4000" >"$dir/$name-window.out" 2>&1 &
  pids+=($!)
  pid=${pids[0]}
  # Settled: the window has the script's last width, then one more second for the frame after it.
  frame="" id=""
  for _ in $(seq 50); do
    read -r id frame < <("$probe" window "$pid")
    [[ ${frame%x*} == "$w" ]] && break
    sleep 0.1
  done
  if [[ ${frame%x*} != "$w" ]]; then
    echo "look-check: resize $name: the window is ${frame:-gone} wide, the script asked for $w" >&2
    fail=1; stop; continue
  fi
  sleep 1
  screencapture -x -o -l"$id" "$dir/$name-capture.png" \
    || { echo "look-check: resize $name: screencapture failed (Screen Recording permission?)" >&2; exit 2; }
  stop
  "$dir/look" --size 720x560 --keys "$script,wait:4000" --snapshot "$root/$dir/$name-snap.png" >"$dir/$name-snap.out" 2>&1 \
    || { echo "look-check: resize $name: the snapshot run failed" >&2; tail -5 "$dir/$name-snap.out" >&2; fail=1; continue; }
  for k in capture snap; do
    "$probe" content "$dir/$name-$k.png" "$w" "$h" "$dir/$name-$k-content.png" || { fail=1; continue 2; }
    sips -s format bmp "$dir/$name-$k-content.png" --out "$dir/$name-$k.bmp" >/dev/null
  done
  "$dir/pixel-parity" "$dir/$name-capture.bmp" "$dir/$name-snap.bmp" >"$dir/$name-parity.txt" 2>&1 \
    || { echo "look-check: resize $name ($size): the window on screen differs from its snapshot" >&2; tail -3 "$dir/$name-parity.txt" >&2; fail=1; }
done

# Checkbox: Wrap's box is at 14,104 points, 16 by 16, so 28,208 px at 2x. Its pixels with 4 points round them on
# screen against its snapshot; then the snapshot's box at the golden's half scale (4x4 px blocks averaged) against
# the golden's ticked default box E, at 6,20 px there, 10x10 px with 1 px of page round it. Kit.ui.testkit's raster
# draws the box's 4 pt radius square at that scale, so the 4 corner pixels (measured: 145 off) are left out: the
# box is compared as two bands, the middle columns and the middle rows, each across the whole box and its page.
pix() { "$probe" crop "$1" 20 200 48 48 48 48 "$2" && sips -s format bmp "$2" --out "${2%.png}.bmp" >/dev/null; }
pix "$dir/still-capture-content.png" "$dir/box-capture.png" && pix "$dir/still-snap-content.png" "$dir/box-snap.png" \
  && "$dir/pixel-parity" "$dir/box-capture.bmp" "$dir/box-snap.bmp" >"$dir/box-parity.txt" 2>&1 \
  || { echo "look-check: checkbox: the box on screen differs from its snapshot" >&2; tail -3 "$dir/box-parity.txt" >&2; fail=1; }
golden=testdata/golden/look/checkbox-light.png
bands=(
  "cols|32 204 24 40|8 20 6 10"
  "rows|24 212 40 24|6 22 10 6"
)
for b in "${bands[@]}"; do
  IFS='|' read -r name snap gold <<<"$b"
  read -r gx gy gw gh <<<"$gold"
  "$probe" shrink "$dir/still-snap.png" $snap 4 "$dir/box-$name-snap.png" \
    && "$probe" crop "$golden" "$gx" "$gy" "$gw" "$gh" "$gw" "$gh" "$dir/box-$name-golden.png" || { fail=1; continue; }
  sips -s format bmp "$dir/box-$name-snap.png" --out "$dir/box-$name-snap.bmp" >/dev/null
  sips -s format bmp "$dir/box-$name-golden.png" --out "$dir/box-$name-golden.bmp" >/dev/null
  "$dir/pixel-parity" "$dir/box-$name-snap.bmp" "$dir/box-$name-golden.bmp" >"$dir/box-$name-parity.txt" 2>&1 \
    || { echo "look-check: checkbox: the snapshot's box ($name) differs from $golden" >&2; tail -1 "$dir/box-$name-parity.txt" >&2; fail=1; }
done

# Focus. A driven window is never really key; focus:out and focus:in stand for the window losing and regaining it
# (004-ui-testing.md). Each run first dismisses the menu the scene opens with, by Escape. Each case's region of the app's last frame: the ring round Cancel after a Tab, the caret in
# the field after a click (inside its border, which keeps its focus colour). Out must equal the unfocused frame;
# in must differ from it.
"$dir/look" --size 720x560 --keys escape,wait:10 --snapshot "$root/$dir/focus-base.png" >"$dir/focus-base.out" 2>&1 \
  || { echo "look-check: focus: the snapshot run failed" >&2; fail=1; }
# The menu is gone: its region (760,180 390x140 px of the 2x frame) differs from the same region with the menu open.
"$dir/look" --size 720x560 --keys wait:10 --snapshot "$root/$dir/focus-open.png" >"$dir/focus-open.out" 2>&1 \
  || { echo "look-check: focus: the menu-open snapshot run failed" >&2; fail=1; }
gone() { # file: its menu region is not the open menu's
  "$probe" crop "$dir/focus-open.png" 760 180 390 140 390 140 "$dir/menu-open-r.png" \
    && "$probe" crop "$1" 760 180 390 140 390 140 "$dir/menu-r.png" || { fail=1; return; }
  sips -s format bmp "$dir/menu-open-r.png" --out "$dir/menu-open-r.bmp" >/dev/null
  sips -s format bmp "$dir/menu-r.png" --out "$dir/menu-r.bmp" >/dev/null
  if "$dir/pixel-parity" "$dir/menu-r.bmp" "$dir/menu-open-r.bmp" >"$dir/menu-parity.txt" 2>&1; then
    echo "look-check: focus: the menu is still open in $1 after the Escape" >&2; fail=1
  fi
}
gone "$dir/focus-base.png"
focus=(
  "ring|tab|0 120 200 90"
  "caret|click:40x166|40 312 160 36"
)
for c in "${focus[@]}"; do
  IFS='|' read -r name first box <<<"$c"
  for k in out in; do
    script="escape,wait:300,$first,wait:300,focus:out,wait:300"
    [[ $k == in ]] && script+=",focus:in,wait:300"
    "$dir/look" --size 720x560 --log-events --ui-script "$script" --snapshot "$root/$dir/focus-$name-$k.png" >"$dir/focus-$name-$k.out" 2>&1 \
      || { echo "look-check: focus $name $k: the driven run failed" >&2; fail=1; continue; }
    grep -q '^event focus out$' "$dir/focus-$name-$k.out" \
      || { echo "look-check: focus $name $k: the app got no focus out" >&2; fail=1; }
    gone "$dir/focus-$name-$k.png"
    read -r x y w h <<<"$box"
    "$probe" crop "$dir/focus-$name-$k.png" "$x" "$y" "$w" "$h" "$w" "$h" "$dir/focus-$name-$k-r.png" \
      && "$probe" crop "$dir/focus-base.png" "$x" "$y" "$w" "$h" "$w" "$h" "$dir/focus-base-$name-r.png" || { fail=1; continue; }
    sips -s format bmp "$dir/focus-$name-$k-r.png" --out "$dir/focus-$name-$k.bmp" >/dev/null
    sips -s format bmp "$dir/focus-base-$name-r.png" --out "$dir/focus-base-$name.bmp" >/dev/null
    same=0
    "$dir/pixel-parity" "$dir/focus-$name-$k.bmp" "$dir/focus-base-$name.bmp" >"$dir/focus-$name-$k-parity.txt" 2>&1 && same=1
    if [[ $k == out && $same == 0 ]]; then
      echo "look-check: focus: the $name still shows with the window's focus out" >&2; fail=1
    elif [[ $k == in && $same == 1 ]]; then
      echo "look-check: focus: the $name does not show again with the window's focus back in" >&2; fail=1
    fi
  done
done

if [[ $drag == 1 ]]; then
  # Live drag: the window comes to the front (a plain one); the drag refuses when another window covers the corner.
  # Each capture's top-left 300x200 points of content must equal the 720x560 snapshot's: the layout is the same at
  # every size there, so a stale frame passes and a stretched one does not.
  rm -f "$dir"/drag-*
  "$dir/look" --size 720x560 >"$dir/drag-app.out" 2>&1 &
  pids+=($!)
  read -r id frame < <("$probe" window "${pids[0]}")
  screencapture -x -o -l"$id" "$dir/drag-0.png"
  dragged=1
  "$probe" drag "${pids[0]}" "$root/$dir/drag" 80,60 160,120 40,30 >"$dir/drag.txt" || { dragged=0; fail=1; }
  stop
  [[ $dragged == 1 ]] || echo "look-check: live drag: no drag, the window's corner is not free (above)" >&2
  s=$(( $(sips -g pixelWidth "$dir/drag-0.png" | awk '/pixelWidth/ {print $2}') / ${frame%x*} ))
  "$probe" crop "$dir/focus-base.png" 0 0 600 400 600 400 "$dir/drag-snap.png"
  sips -s format bmp "$dir/drag-snap.png" --out "$dir/drag-snap.bmp" >/dev/null
  for n in 0 $([[ $dragged == 1 ]] && echo 1 2 3); do
    "$probe" crop "$dir/drag-$n.png" 0 $((32 * s)) $((300 * s)) $((200 * s)) 600 400 "$dir/drag-$n-tl.png" || { fail=1; continue; }
    sips -s format bmp "$dir/drag-$n-tl.png" --out "$dir/drag-$n.bmp" >/dev/null
    "$dir/pixel-parity" "$dir/drag-$n.bmp" "$dir/drag-snap.bmp" >"$dir/drag-$n-parity.txt" 2>&1 \
      || { echo "look-check: live drag: capture $n ($dir/drag-$n.png) is not the controls at the top left, unstretched" >&2; tail -1 "$dir/drag-$n-parity.txt" >&2; fail=1; }
  done
fi

BAYAN="$bayan" scripts/driver-look-macos.sh || { echo "look-check: scripts/driver-look-macos.sh failed" >&2; fail=1; }

[[ $fail == 0 ]] && echo "look-check: tab walk of $steps steps equals $expected; pointer shapes as set; ${#cases[@]} resizes on screen equal their snapshots; checkbox equals its snapshot and golden; focus out hides the ring and caret, in shows them$([[ $drag == 1 ]] && echo "; live drag keeps the layout top left")"
exit $fail
