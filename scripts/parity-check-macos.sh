#!/usr/bin/env bash
# what: native parity, spec 016 (macOS slice): Lawh's controls gallery against its AppKit and SwiftUI twins
#       (native-twins/macos/), on the same flags and scripts. Perf: launch to first frame to quit, peak footprint, the
#       perf-check 3,103-event driven run, typing, scrolling and scripted resize per event, live-resize frame time
#       (a real held drag, as driver-resize-macos.sh), CPU at idle. Look: a window capture of each, English and
#       Arabic, against Lawh's (parity-probe diff). Accessibility: the AX tree's `role|label` lines, diffed against
#       Lawh's. Prints one side-by-side table (Lawh, AppKit, SwiftUI, Lawh÷AppKit, Lawh÷SwiftUI) and keeps every
#       capture, dump and log in tmp/parity/. Reports only: no pass rule yet (spec 016 R7). About 2 minutes.
# use:  caffeinate -dimsu bash scripts/parity-check-macos.sh            # everything
#       bash scripts/parity-check-macos.sh --no-drag                    # without the real-pointer drag
#       BAYAN=<bayan> picks the compiler; LAWH_GALLERY=<binary> skips building the gallery. Needs an awake, unlocked
#       screen and Accessibility and Screen Recording permission for the terminal; do not run another real-mouse
#       script at the same time. Exit 0 measured, 1 a measurement failed, 2 cannot run.
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "parity-check: macOS only" >&2; exit 2; }
((BASH_VERSINFO[0] >= 4)) || { echo "parity-check: needs bash 4 or later (brew install bash)" >&2; exit 2; }
drag=1
case ${1:-} in "") ;; --no-drag) drag=0 ;; *) echo "usage: parity-check-macos.sh [--no-drag]" >&2; exit 2 ;; esac
screen=$(osascript -l JavaScript -e 'ObjC.import("CoreGraphics");$.CGDisplayIsAsleep($.CGMainDisplayID())+" "+(ObjC.deepUnwrap($.CGSessionCopyCurrentDictionary())["CGSSessionScreenIsLocked"]||0)')
[[ "$screen" == "0 0" ]] || { echo "parity-check: the display is asleep or the screen locked ($screen); run under caffeinate -dimsu, unlocked" >&2; exit 2; }

dir=tmp/parity
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
lawh=${LAWH_GALLERY:-}
if [[ -z $lawh ]]; then
  bayan=${BAYAN:-$(command -v bayan || true)}
  [[ -n $bayan ]] || { echo "parity-check: no bayan; set BAYAN" >&2; exit 2; }
  "$bayan" build demo/gallery/main.byn -o "$dir/gallery" >>"$log" 2>&1 || { tail -20 "$log" >&2; echo "parity-check: cannot build the gallery" >&2; exit 1; }
  lawh=$dir/gallery
fi
bash native-twins/macos/build.sh "$dir" || exit 1
swiftc -O scripts/ax/axprobe.swift -o "$dir/axprobe" >>"$log" 2>&1 || { echo "parity-check: cannot build axprobe" >&2; exit 1; }
probe=$dir/parity-probe
"$dir/axprobe" check || { echo "parity-check: the terminal needs Accessibility and Screen Recording permission" >&2; exit 2; }

apps=(lawh appkit swiftui)
# cmd <app>: its command line, English; LOCALE=ar for Arabic (Lawh switches with cmd-2, as its users do).
cmd() {
  case $1 in
    lawh) echo "$lawh --locales src/demos/gallery/locales" ;;
    appkit) echo "$dir/appkit-gallery --locales src/demos/gallery/locales" ;;
    swiftui) echo "$dir/swiftui-gallery --locales src/demos/gallery/locales" ;;
  esac
}
# script <app> <steps>: the steps, Arabic first when LOCALE=ar (Lawh: cmd-2; the twins take --locale ar).
lead() { [[ ${LOCALE:-en} == ar && $1 == lawh ]] && echo "cmd-2," || true; }
flags() { [[ ${LOCALE:-en} == ar && $1 != lawh ]] && echo "--locale ar" || true; }
now() { perl -MTime::HiRes=time -e 'printf "%.4f", time'; }
declare -A val
failed=0

# timed <app> <name> <steps>: one driven run at 900x640; its wall ms in val[app.name.ms], peak footprint MB in
# val[app.name.mb].
timed() {
  local app=$1 name=$2 steps=$3 t0 t1 rc
  t0=$(now)
  # shellcheck disable=SC2046
  /usr/bin/time -l $(cmd "$app") $(flags "$app") --size 900x640 --ui-script "$(lead "$app")$steps" \
    >"$dir/$app-$name.out" 2>"$dir/$app-$name.time"
  rc=$?
  t1=$(now)
  if [[ $rc != 0 ]]; then
    echo "parity-check: $app $name exited $rc ($dir/$app-$name.time)" >&2; failed=1; return
  fi
  val[$app.$name.ms]=$(awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.0f", (b - a) * 1000 }')
  val[$app.$name.mb]=$(awk '/peak memory footprint/ { printf "%.1f", $1 / 1048576 }' "$dir/$app-$name.time")
}

# median of the arguments
median() { printf '%s\n' "$@" | sort -n | awk '{ a[NR] = $1 } END { print a[int((NR + 1) / 2)] }'; }

# The perf-check run: 3 Tabs, then 1,000 text, right, left triples with a resize after every tenth.
long=tab,tab,tab
for ((i = 0; i < 1000; i++)); do
  long+=,text:61,right,left
  if ((i % 10 == 9)); then long+=,resize:$((600 + (i / 10) % 40 * 5))x$((500 + (i / 10) % 30 * 3)); fi
done
typing=click:200x112$(printf ',text:61%.0s' $(seq 500))
scrolling=$(printf 'scroll:0x-12@450x400,%.0s' $(seq 500))$(printf 'scroll:0x12@450x400,%.0s' $(seq 500))
scrolling=${scrolling%,}
resizing=$(for ((i = 0; i < 100; i++)); do printf 'resize:%dx%d,' $((700 + i % 20 * 10)) $((500 + i % 10 * 10)); done)
resizing=${resizing%,}

for app in "${apps[@]}"; do
  echo "parity-check: $app" >&2
  runs=()
  for _ in 1 2 3 4 5; do timed "$app" launch wait:1; runs+=("${val[$app.launch.ms]:-}"); done
  val[$app.launch.ms]=$(median "${runs[@]}")
  timed "$app" long "$long"
  timed "$app" typing "$typing"
  timed "$app" scrolling "$scrolling"
  timed "$app" resizing "$resizing"
  base=${val[$app.launch.ms]:-0}
  for m in typing:501 scrolling:1000 resizing:100; do
    n=${m%:*} k=${m#*:}
    [[ -n ${val[$app.$n.ms]:-} ]] && val[$app.$n.per]=$(awk -v t="${val[$app.$n.ms]}" -v b="$base" -v k="$k" 'BEGIN { printf "%.2f", (t - b) / k }')
  done

  # Idle CPU and the AX tree: a window left alone (no script), English.
  # shellcheck disable=SC2046
  $(cmd "$app") --size 900x640 >"$dir/$app-idle.out" 2>&1 &
  pid=$!
  sleep 2
  val[$app.idle]=$("$probe" idle "$pid" 5 | sed 's/cpu_ms=//')
  "$probe" ax "$pid" >"$dir/$app-ax.txt" || failed=1
  kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null

  # Look: a window capture, English and Arabic.
  for loc in en ar; do
    # shellcheck disable=SC2046
    LOCALE=$loc; $(cmd "$app") $(flags "$app") --size 900x640 --ui-script "$(lead "$app")wait:2500" >/dev/null 2>&1 &
    pid=$!
    read -r id _ < <("$dir/axprobe" window "$pid")
    sleep 1.5
    screencapture -x -o -l"$id" "$dir/look-$app-$loc.png"
    wait "$pid" 2>/dev/null
  done
  LOCALE=en

  # Live resize: a real held drag of the corner; the app logs `live <w>x<h> <µs>` per size.
  if ((drag)); then
    # shellcheck disable=SC2046
    $(cmd "$app") --size 900x640 --log-events >"$dir/$app-drag.out" 2>&1 &
    pid=$!
    "$dir/axprobe" window "$pid" >/dev/null
    "$dir/axprobe" drag "$pid" "$root/$dir/drag-$app" 80,60 160,120 240,180 >/dev/null || echo "parity-check: $app: no drag" >&2
    "$dir/axprobe" close "$pid" 2>/dev/null || true
    for _ in $(seq 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
    kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
    frames=$(grep -c '^live ' "$dir/$app-drag.out")
    ((frames > 0)) && val[$app.drag]=$(median $(awk '/^live / { print $3 / 1000 }' "$dir/$app-drag.out"))
  fi
done

for app in appkit swiftui; do
  for loc in en ar; do
    val[$app.look.$loc]=$("$probe" diff "$dir/look-lawh-$loc.png" "$dir/look-$app-$loc.png" | sed 's/mean=\([0-9.]*\).*/\1/')
  done
  # AX: `role|label` lines as multisets; matched, only in Lawh, only in the twin.
  sort "$dir/lawh-ax.txt" >"$dir/ax-lawh.sorted"
  sort "$dir/$app-ax.txt" >"$dir/ax-$app.sorted"
  comm -23 "$dir/ax-lawh.sorted" "$dir/ax-$app.sorted" >"$dir/ax-only-lawh-vs-$app.txt"
  comm -13 "$dir/ax-lawh.sorted" "$dir/ax-$app.sorted" >"$dir/ax-only-$app.txt"
  val[$app.ax]="$(comm -12 "$dir/ax-lawh.sorted" "$dir/ax-$app.sorted" | wc -l | tr -d ' ') same, $(wc -l <"$dir/ax-only-lawh-vs-$app.txt" | tr -d ' ') Lawh only, $(wc -l <"$dir/ax-only-$app.txt" | tr -d ' ') twin only"
done

# row <label> <key>: Lawh, AppKit, SwiftUI and the ratios.
row() {
  local l=${val[lawh.$2]:-?} a=${val[appkit.$2]:-?} s=${val[swiftui.$2]:-?}
  ratio() { awk -v x="$1" -v y="$2" 'BEGIN { if (x + 0 == 0 || y + 0 == 0) print "-"; else printf "%.2f", x / y }'; }
  printf '| %-42s | %9s | %9s | %9s | %7s | %7s |\n' "$1" "$l" "$a" "$s" "$(ratio "$l" "$a")" "$(ratio "$l" "$s")"
}
echo
printf '| %-42s | %9s | %9s | %9s | %7s | %7s |\n' metric Lawh AppKit SwiftUI "L/AppKit" "L/SwiftUI"
echo "|--------------------------------------------|-----------|-----------|-----------|---------|---------|"
row "launch, first frame, quit (ms, median 5)" launch.ms
row "peak footprint at launch (MB)" launch.mb
row "3,103-event run (ms)" long.ms
row "3,103-event run peak footprint (MB)" long.mb
row "typing, per key (ms)" typing.per
row "scrolling, per scroll (ms)" scrolling.per
row "scripted resize, per size (ms)" resizing.per
row "live resize, drag to frame (ms, median)" drag
row "CPU at idle over 5 s (ms)" idle
echo
echo "look, mean channel difference from Lawh (%): AppKit en ${val[appkit.look.en]:-?}, ar ${val[appkit.look.ar]:-?}; SwiftUI en ${val[swiftui.look.en]:-?}, ar ${val[swiftui.look.ar]:-?}"
echo "AX role|label against Lawh: AppKit ${val[appkit.ax]:-?}; SwiftUI ${val[swiftui.ax]:-?} ($dir/ax-only-*.txt)"
exit $failed
