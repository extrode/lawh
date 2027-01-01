#!/usr/bin/env bash
# what: memory and speed release gate: measures each metric in testdata/perf/budgets.txt and fails any over its
#       ceiling. Headless: the controls gallery's own loop, 30 runs of 500 typed frames on UiTest.fake (peak resident
#       size and wall time, tools/budget `gallery`), Pipeline.frame of 1,000 nodes and the input bench's commits
#       (tools/budget `frame`, `input`), and on macOS the bytes each frame leaks while the gallery's spinner turns
#       (`leaks --atExit` at 200 and 500 frames, the difference per frame: start-up cancels out). Native (macOS, awake
#       unlocked screen): the gallery in a driven window on a fixed --ui-script of 3,103 events (Tab, text, arrows, a
#       resize every tenth): peak footprint and wall time (/usr/bin/time -l), and leaked bytes per event (`leaks
#       --atExit` at 3 and 3,103 events, the difference per event: start-up cancels out). One line per metric:
#       value, ceiling, ok or FAIL. Builds into tmp/perf/. About 1 to 2 minutes.
# use:  bash scripts/perf-check.sh             # headless, and native on macOS
#       bash scripts/perf-check.sh --headless  # headless only (release-check gate `perf`)
#       bash scripts/perf-check.sh --native    # native only (release-check gate `perf-native`)
#       BAYAN=<bayan> picks the compiler. Exit 0 when every metric is within its ceiling, 1 on any FAIL or a
#       measurement that could not be taken, 2 on a usage error. A new baseline goes in budgets.txt by hand.
set -uo pipefail
cd "$(dirname "$0")/.."
mode=${1:-all}
case $mode in all|--headless|--native) ;; *) echo "usage: perf-check.sh [--headless|--native]" >&2; exit 2 ;; esac
bayan=${BAYAN:-$(command -v bayan)}
[[ -n $bayan ]] || { echo "perf-check: no bayan; set BAYAN" >&2; exit 2; }
budgets=testdata/perf/budgets.txt
dir=tmp/perf
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
failed=0

# check <metric> <value>: the value against the metric's ceiling in budgets.txt.
check() {
  local name=$1 value=${2:-}
  local ceiling
  ceiling=$(awk -v n="$name" '$1 == n { print $3 }' "$budgets")
  if [[ -z $ceiling ]]; then
    printf 'FAIL %-38s %12s  no ceiling in %s\n' "$name" "${value:-?}" "$budgets"; failed=1; return
  fi
  if [[ -z $value ]]; then
    printf 'FAIL %-38s %12s  ceiling %s (not measured)\n' "$name" "?" "$ceiling"; failed=1; return
  fi
  if awk -v v="$value" -v c="$ceiling" 'BEGIN { exit !(v <= c) }'; then
    printf 'ok   %-38s %12s  ceiling %s\n' "$name" "$value" "$ceiling"
  else
    printf 'FAIL %-38s %12s  ceiling %s\n' "$name" "$value" "$ceiling"; failed=1
  fi
}

build() {
  "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { tail -20 "$log" >&2; echo "perf-check: cannot build $1" >&2; exit 1; }
}

# peak <file>: peak resident size in MB from a `/usr/bin/time` report (-l on macOS, -v on Linux).
peak() {
  awk '/maximum resident set size/ { printf "%.1f", $1 / 1048576 }
       /Maximum resident set size/ { printf "%.1f", $NF / 1024 }' "$1"
}

# field <key> <line…>: the value of `key=<value>` in the lines.
field() { tr ' ' '\n' <<<"$2" | awk -F= -v k="$1" '$1 == k { print $2; exit }'; }

# leaked <file>: the total leaked bytes of a `leaks` report; it exits 1 when it finds any, so only the report counts.
leaked() { awk '/leaks for [0-9]+ total leaked bytes/ { for (i = 1; i <= NF; i++) if ($i == "for") { print $(i + 1); exit } }' "$1"; }

if [[ $mode != --native ]]; then
  build tools/budget/main.byn "$dir/budget"
  if [[ $(uname) == Darwin ]]; then timing=(-l); else timing=(-v); fi
  out=$(/usr/bin/time "${timing[@]}" "$dir/budget" gallery 30 500 typing 2>"$dir/gallery.time")
  check headless.gallery-peak-mb "$(peak "$dir/gallery.time")"
  check headless.gallery-ms "$(field ms "$out")"
  out=$("$dir/budget" frame 1000 100)
  check speed.frame-1000-median-ms "$(field median_ms "$out")"
  out=$("$dir/budget" input 30)
  check speed.input-key-commit-ms "$(field commit_median_ms "$(grep '^kind=key ' <<<"$out")")"
  check speed.input-area-key-commit-ms "$(field commit_median_ms "$(grep '^kind=area-key ' <<<"$out")")"
  check speed.input-resize-commit-ms "$(field commit_median_ms "$(grep '^kind=resize ' <<<"$out")")"
  check speed.input-first-ms "$(field first_ms "$(grep '^first_ms=' <<<"$out")")"
  if [[ $(uname) == Darwin ]]; then
    leaks --atExit -- "$dir/budget" gallery 1 200 >"$dir/leaks-200.out" 2>&1
    leaks --atExit -- "$dir/budget" gallery 1 500 >"$dir/leaks-500.out" 2>&1
    few=$(leaked "$dir/leaks-200.out")
    many=$(leaked "$dir/leaks-500.out")
    check headless.frame-leaked-bytes "$([[ -n $few && -n $many ]] && awk -v a="$few" -v b="$many" 'BEGIN { printf "%.0f", (b - a) / 300 }')"
  fi
fi

if [[ $mode != --headless && $(uname) == Darwin ]]; then
  bash scripts/stamp-build.sh
  build demo/gallery/main.byn "$dir/gallery"
  bash scripts/stamp-build.sh --reset
  # 3 Tabs, then 3,100 events: text, right, left, with a resize after every tenth triple.
  script=tab,tab,tab
  for ((i = 0; i < 1000; i++)); do
    script+=,text:61,right,left
    if ((i % 10 == 9)); then script+=,resize:$((600 + (i / 10) % 40 * 5))x$((500 + (i / 10) % 30 * 3)); fi
  done
  events=$(tr ',' '\n' <<<"$script" | wc -l | tr -d ' ')
  run=("$dir/gallery" --locales src/demos/gallery/locales --size 640x480 --ui-script)
  t0=$(perl -MTime::HiRes=time -e 'printf "%.3f", time')
  /usr/bin/time -l "${run[@]}" "$script" >"$dir/native.out" 2>"$dir/native.time"
  rc=$?
  t1=$(perl -MTime::HiRes=time -e 'printf "%.3f", time')
  if [[ $rc == 0 ]]; then
    check native.gallery-peak-footprint-mb "$(awk '/peak memory footprint/ { printf "%.1f", $1 / 1048576 }' "$dir/native.time")"
    check native.gallery-wall-s "$(awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.2f", b - a }')"
  else
    echo "perf-check: the driven gallery exited $rc (tail of $dir/native.time):" >&2; tail -5 "$dir/native.time" >&2
    check native.gallery-peak-footprint-mb ""
    check native.gallery-wall-s ""
  fi
  leaks --atExit -- "${run[@]}" tab,tab,tab >"$dir/leaks-start.out" 2>&1
  leaks --atExit -- "${run[@]}" "$script" >"$dir/leaks.out" 2>&1
  start=$(leaked "$dir/leaks-start.out")
  bytes=$(leaked "$dir/leaks.out")
  check native.gallery-leaked-bytes-per-event "$([[ -n $start && -n $bytes ]] && awk -v a="$start" -v b="$bytes" -v n="$events" 'BEGIN { printf "%.0f", (b - a) / (n - 3) }')"
elif [[ $mode == --native ]]; then
  echo "perf-check: the native part needs macOS" >&2
  exit 1
fi
exit $failed
