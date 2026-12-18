#!/usr/bin/env bash
# what: spec 011 T1 (R15): the budget measurement run, on what exists today. Measures, on this Mac:
#       - text field input to updated frame: the per-action overhead scripts/driver-check-macos.sh prints for the
#         bidi-caret demo (a TextField in a real window; action start to settled frame), median and p95;
#       - Pipeline.frame for 100 and 1,000 styled nodes (tools/budget/main.byn, `.card` nodes of the window demo's
#         sheet, a fresh width each frame, fake measurer): median and p95 over 30 frames, and bytes of peak memory per
#         frame (peak resident size of a 100-frame process minus a build-only process, over 100);
#       - first frame of the window demo: wall time of `window --snapshot` (process start to exit, so it includes
#         launch and the PNG write), median and p95 over 10 runs;
#       - memory slope over 10,000 typing events and over 10,000 scroll events: peak resident size of headless
#         bidi-caret runs with 0, 2,500, 5,000 and 10,000 events, as a least-squares slope in bytes per event.
#         Bayān 0.5.1 never frees heap, so a non-zero slope is expected, not a finding about the kit.
#       Writes budget/<date>-<shortsha>.json with machine model, macOS version and commit. Nothing is enforced: exit 0
#       when every measurement was taken, 1 naming those that could not be. Do not use the Mac while it runs (the
#       driver check needs the Accessibility grant and posts input to the demo windows). macOS only.
#
#       `--compare <before-dir>` (spec 012 T23, R12) is a different run: it skips the driver check and the memory
#       slopes, builds the window demo, the bidi-caret demo and tools/budget in <before-dir> (a checkout of the commit
#       before the work, read-only here) and in this tree, and measures per tree the binary size of both demos, the
#       window first frame (wall of `window --snapshot`, 10 runs, trees interleaved) and its peak resident bytes,
#       and `budget frame 100 30` / `frame 1000 30` (median and p95, whole invocations alternated). It also times
#       `budget lookup` (this tree only) at 10, 1,000 and 10,000 messages. Writes
#       budget/<date>-<shortsha>-l10n.json with before, after and delta per metric.
#
#   BAYAN=<bayan with extern c> scripts/budget-macos.sh
#   BAYAN=<bayan with extern c> scripts/budget-macos.sh --compare <before-dir>
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "budget-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "budget-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

compare=""
if [[ ${1:-} == --compare ]]; then
  compare=${2:-}
  [[ -d $compare ]] || { echo "budget-macos.sh: --compare needs the before checkout directory" >&2; exit 2; }
  compare=$(cd "$compare" && pwd)
fi

dir=tmp/budget
mkdir -p "$dir" budget
log=$dir/build.log
: >"$log"
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "budget: cannot build $1" >&2; exit 1; }; }
if [[ -z $compare ]]; then
  bash scripts/stamp-build.sh
  build tools/budget/main.byn "$dir/budget"
  build demo/window/main.byn "$dir/window"
  build demo/bidi-caret/main.byn "$dir/bidi-caret"
  bash scripts/stamp-build.sh --reset
fi
tool=$dir/budget
"$bayan" test tools/budget/stats >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "budget: the arithmetic tests (tools/budget/stats) fail" >&2; exit 1; }

failed=()
json=()   # one `"name": {…}` per measurement taken
runs_frame=30
runs_first=10
mem_frames=100
points=(0 2500 5000 10000)

field() { sed -n "s/.*$2=\([-0-9.]*\).*/\1/p" <<<"$1"; }   # field <line> <key>
# peak resident size in bytes of one run of a command
rss() { /usr/bin/time -l "$@" 2>&1 >/dev/null | sed -n 's/^ *\([0-9][0-9]*\)  maximum resident set size.*/\1/p'; }
# wall milliseconds of <n> runs of a command, space separated
wall() {
  python3 -I -c '
import subprocess, sys, time
for _ in range(int(sys.argv[1])):
    t = time.monotonic_ns()
    subprocess.run(sys.argv[2:], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    print((time.monotonic_ns() - t) / 1e6, end=" ")
' "$@"
}

# finish <name suffix> <extra json line>: write budget/<date>-<sha><suffix>.json and exit.
finish() {
  sha=$(git rev-parse --short HEAD)
  dirty=false
  [[ -z $(git status --porcelain -- src tools demo driver scripts) ]] || dirty=true
  out=budget/$(date +%F)-$sha$1.json
  {
    echo "{"
    echo "  \"machine\": \"$(sysctl -n hw.model)\","
    echo "  \"cpu\": \"$(sysctl -n machdep.cpu.brand_string)\","
    echo "  \"macos\": \"$(sw_vers -productVersion) ($(sw_vers -buildVersion))\","
    echo "  \"commit\": \"$sha\","
    echo "  \"uncommitted_changes\": $dirty,"
    echo "  \"bayan\": \"$("$bayan" --version 2>&1 | head -1)\","
    [[ -z ${2:-} ]] || echo "  $2"
    echo "  \"measurements_failed\": [$(for f in "${failed[@]+"${failed[@]}"}"; do printf '"%s",' "$f"; done | sed 's/,$//')],"
    echo "  \"metrics\": {"
    last=$((${#json[@]} - 1))
    for i in "${!json[@]}"; do
      if [[ $i == "$last" ]]; then echo "    ${json[$i]}"; else echo "    ${json[$i]},"; fi
    done
    echo "  }"
    echo "}"
  } >"$out"
  cat "$out"
  if [[ ${#failed[@]} -gt 0 ]]; then
    echo "budget: could not measure: $(IFS=';'; echo "${failed[*]}")" >&2
    exit 1
  fi
  echo "budget: wrote $out"
  exit 0
}

# --compare: before and after trees, interleaved, for spec 012 R12.
# metric <name> <unit> <before> <after>: one json entry with the delta.
metric() {
  awk -v n="$1" -v u="$2" -v b="$3" -v a="$4" 'BEGIN { printf "\"%s\": {\"unit\": \"%s\", \"before\": %s, \"after\": %s, \"delta\": %.3f, \"delta_pct\": %.1f}", n, u, b, a, a - b, (b == 0 ? 0 : (a - b) * 100 / b) }'
}
# median of the numbers given
med() { field "$("$tool" stat "$@")" median; }
if [[ -n $compare ]]; then
  before_sha=$(cd "$compare" && git rev-parse --short HEAD) || { echo "budget: $compare is not a git checkout" >&2; exit 1; }
  mkdir -p "$dir/before" "$dir/after"
  buildin() { (cd "$1" && "$bayan" build "$2" -o "$root/$3") >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "budget: cannot build $2 in $1" >&2; exit 1; }; }
  for side in before after; do
    tree=$compare; [[ $side == after ]] && tree=$root
    buildin "$tree" demo/window/main.byn "$dir/$side/window"
    buildin "$tree" demo/bidi-caret/main.byn "$dir/$side/bidi-caret"
    # driver/look links kit.ui.control (and, after 012, kit.locale); the demos above do not import kit.locale.
    buildin "$tree" driver/look/main.byn "$dir/$side/look"
    buildin "$tree" tools/budget/main.byn "$dir/$side/budget"
  done
  b=$dir/before a=$dir/after
  tool=$a/budget
  snap="$root/$dir/window-first.png"
  wflags=(--size 900x560 --snapshot "$snap" --keys text:61)
  # one untimed warm-up run of each binary
  for side in before after; do
    "$dir/$side/window" "${wflags[@]}" >/dev/null 2>&1
    "$dir/$side/bidi-caret" --size 900x240 --keys text:61 --snapshot "$snap" --pasteboard "lawh.budget.$$" >/dev/null 2>&1
    "$dir/$side/budget" frame 100 1 >/dev/null 2>&1
  done
  sz() { stat -f %z "$1" 2>/dev/null; }
  for demo in window bidi-caret look; do
    sb=$(sz "$b/$demo"); sa=$(sz "$a/$demo")
    if [[ -n $sb && -n $sa ]]; then json+=("$(metric "binary_$demo" bytes "$sb" "$sa")"); else failed+=("binary size of $demo"); fi
  done
  json+=('"binary_look_note": "driver/look source differs between trees: before passes strings, after passes Text"')
  # window first frame, runs interleaved b, a, b, a, ...
  tb="" ta=""
  for _ in $(seq "$runs_first"); do
    tb="$tb $(wall 1 "$b/window" "${wflags[@]}")"
    ta="$ta $(wall 1 "$a/window" "${wflags[@]}")"
  done
  rb=$(rss "$b/window" "${wflags[@]}"); ra=$(rss "$a/window" "${wflags[@]}")
  if [[ -n ${tb// /} && -n ${ta// /} ]]; then
    lb=$("$tool" stat $tb); la=$("$tool" stat $ta)
    json+=("$(metric window_first_frame_median ms "$(field "$lb" median)" "$(field "$la" median)")")
    json+=("$(metric window_first_frame_p95 ms "$(field "$lb" p95)" "$(field "$la" p95)")")
  else
    failed+=("window demo first frame")
  fi
  if [[ -n $rb && -n $ra ]]; then json+=("$(metric window_peak_resident bytes "$rb" "$ra")"); else failed+=("window demo peak resident size"); fi
  # Pipeline.frame, whole invocations alternated; the median of the invocations' medians and of their p95s
  inv=5
  for n in 100 1000; do
    mb="" pb="" ma="" pa=""
    for _ in $(seq "$inv"); do
      lb=$("$b/budget" frame "$n" "$runs_frame"); la=$("$a/budget" frame "$n" "$runs_frame")
      mb="$mb $(field "$lb" median_ms)"; pb="$pb $(field "$lb" p95_ms)"
      ma="$ma $(field "$la" median_ms)"; pa="$pa $(field "$la" p95_ms)"
    done
    if [[ -n ${mb// /} && -n ${ma// /} ]]; then
      json+=("$(metric "pipeline_frame_${n}_median" ms "$(med $mb)" "$(med $ma)")")
      json+=("$(metric "pipeline_frame_${n}_p95" ms "$(med $pb)" "$(med $pa)")")
    else
      failed+=("Pipeline.frame $n nodes")
    fi
  done
  # message lookup by catalog size (this tree only)
  lk=""
  declare -A pl ar sh
  for n in 10 1000 10000; do
    line=$("$a/budget" lookup "$n" 30)
    pl[$n]=$(field "$line" plain_ns); ar[$n]=$(field "$line" arg_ns); sh[$n]=$(field "$line" shown_ns)
    if [[ -z ${pl[$n]} || -z ${ar[$n]} || -z ${sh[$n]} ]]; then failed+=("lookup at $n messages"); continue; fi
    lk="$lk\"messages_$n\": {\"messages_of_each_kind\": $n, \"samples\": 30, \"lookups_per_sample\": 10000, \"plain_ns\": ${pl[$n]}, \"arg_ns\": ${ar[$n]}, \"shown_ns\": ${sh[$n]}}, "
  done
  # the same 10 ids of each kind in the 10,000-message catalog: catalog size without the larger working set
  line=$("$a/budget" lookup 10000 30 10)
  hp=$(field "$line" plain_ns); ha=$(field "$line" arg_ns); hs=$(field "$line" shown_ns)
  if [[ -n $hp && -n $ha && -n $hs ]]; then
    lk="$lk\"messages_10000_ids_10\": {\"messages_of_each_kind\": 10000, \"distinct_ids_of_each_kind\": 10, \"samples\": 30, \"lookups_per_sample\": 10000, \"plain_ns\": $hp, \"arg_ns\": $ha, \"shown_ns\": $hs}, "
  else
    failed+=("lookup of 10 ids at 10000 messages")
  fi
  if [[ -n ${pl[10]:-} && -n ${pl[10000]:-} ]]; then
    ratio=$(awk -v p0="${pl[10]}" -v p1="${pl[10000]}" -v a0="${ar[10]}" -v a1="${ar[10000]}" -v s0="${sh[10]}" -v s1="${sh[10000]}" 'BEGIN { printf "\"ratio_10000_over_10\": {\"plain\": %.3f, \"arg\": %.3f, \"shown\": %.3f}", p1 / p0, a1 / a0, s1 / s0 }')
    json+=("\"message_lookup\": {\"what\": \"ns per Catalogs.resolve (plain, one-argument) and Catalogs.shown (plain) lookup, median of samples of 10000 lookups, this tree\", ${lk}${ratio}}")
  fi
  finish -l10n "\"before\": \"$before_sha\","
fi

# Pipeline.frame time and memory, 100 and 1,000 styled nodes.
for n in 100 1000; do
  line=$("$tool" frame "$n" "$runs_frame")
  base=$(rss "$tool" frame "$n" 0)
  full=$(rss "$tool" frame "$n" "$mem_frames")
  if [[ -z $line || -z $base || -z $full ]]; then
    failed+=("Pipeline.frame $n nodes")
    continue
  fi
  per=$("$tool" slope "0:$base" "$mem_frames:$full" | sed 's/slope=//')
  json+=("\"pipeline_frame_$n\": {\"nodes\": $n, \"runs\": $runs_frame, \"median_ms\": $(field "$line" median_ms), \"p95_ms\": $(field "$line" p95_ms), \"first_frame_ms\": $(field "$line" first_ms), \"memory_runs\": $mem_frames, \"peak_bytes_build_only\": $base, \"peak_bytes_after_runs\": $full, \"bytes_per_frame\": $per}")
done

# First frame of the window demo (headless snapshot, wall time).
times=$(wall "$runs_first" "$dir/window" --size 900x560 --snapshot "$root/$dir/window-first.png" --keys text:61) || times=""
if [[ -n $times ]]; then
  line=$("$tool" stat $times)
  json+=("\"window_first_frame\": {\"what\": \"wall time of window --snapshot, process start to exit\", \"runs\": $runs_first, \"median_ms\": $(field "$line" median), \"p95_ms\": $(field "$line" p95)}")
else
  failed+=("window demo first frame")
fi

# Memory slope over typing and scroll events (bidi-caret, headless).
for kind in typing scroll; do
  # Typing is an insert then a backspace, so the text stays short and the cost per event does not grow.
  if [[ $kind == typing ]]; then key=text:61,backspace; else key=scroll:0x-12@100x100; fi
  series=()
  ok=1
  events_per=1
  [[ $kind == typing ]] && events_per=2
  for k in "${points[@]}"; do
    if [[ $k == 0 ]]; then keys=text:61; else keys=$(yes "$key" | head -n $((k / events_per)) | paste -sd, -); fi
    bytes=$(rss "$dir/bidi-caret" --size 900x240 --keys "$keys" --snapshot "$root/$dir/slope.png" --pasteboard "lawh.budget.$$")
    [[ -n $bytes ]] || { ok=0; break; }
    series+=("$k:$bytes")
  done
  if [[ $ok == 1 ]]; then
    slope=$("$tool" slope "${series[@]}" | sed 's/slope=//')
    json+=("\"memory_slope_$kind\": {\"events\": 10000, \"points_events_bytes\": \"${series[*]}\", \"bytes_per_event\": $slope, \"note\": \"Bayan 0.5.1 never frees heap: a non-zero slope is expected\"}")
  else
    failed+=("memory slope over $kind events")
  fi
done

# Text field input to updated frame: the driver check's per-action overhead.
scripts/driver-check-macos.sh >"$dir/driver-check.out" 2>&1 || true
over=$(sed -n 's/^driver-check: overhead bidi-caret: \([0-9]*\) actions, median \([0-9.]*\) ms, p95 \([0-9.]*\) ms$/\1 \2 \3/p' "$dir/driver-check.out")
if [[ -n $over ]]; then
  set -- $over
  json+=("\"text_field_input_to_frame\": {\"what\": \"driver action start to settled frame, bidi-caret demo (TextField), real window\", \"runs\": $1, \"median_ms\": $2, \"p95_ms\": $3}")
else
  failed+=("text field input to updated frame (driver check printed no overhead line; see $dir/driver-check.out)")
fi

finish ""
