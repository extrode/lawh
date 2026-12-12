#!/usr/bin/env bash
# what: real-window checks of driver/look from outside the process (docs/architecture/004-ui-testing.md, "Outside
#       the window"), so VoiceOver focus and live resize need no hand check. macOS only.
#       Tab walk: a plain window of driver/look gets Tabs posted to its pid only; after each, the probe
#       (scripts/ax/axprobe.swift) reads the app's focused element, AXRole and AXTitle or AXDescription, as VoiceOver
#       does. The walk must equal scripts/ax/look-tab-walk.txt; the disabled "Off" button is never in it.
#       Resize: a driven window (`--ui-script`) is resized larger, smaller, below the controls' size, and through 10
#       sizes in a row; once settled, `screencapture -l<window id>` of it, content view only, must match the
#       `--keys --snapshot` of the same script within pixel-parity's tolerance: same layout, not stretched.
#
#   BAYAN=<bayan with extern c> scripts/look-check-macos.sh     # 0 = all hold, 1 = a check failed, 2 = cannot run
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

# Resize. name|script; each window starts at 720x560 and its script ends with a wait to be captured in.
rapid=""
for s in 760x600 680x520 800x640 640x480 840x680 600x440 880x720 560x400 920x760 700x540; do rapid+="resize:$s,"; done
cases=(
  "larger|resize:1000x720"
  "smaller|resize:560x420"
  "below|resize:200x150"
  "rapid|${rapid%,}"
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

[[ $fail == 0 ]] && echo "look-check: tab walk of $steps steps equals $expected; ${#cases[@]} resizes on screen equal their snapshots"
exit $fail
