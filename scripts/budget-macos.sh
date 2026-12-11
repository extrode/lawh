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
#   BAYAN=<bayan with extern c> scripts/budget-macos.sh
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "budget-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "budget-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/budget
mkdir -p "$dir" budget
log=$dir/build.log
: >"$log"
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "budget: cannot build $1" >&2; exit 1; }; }
build tools/budget/main.byn "$dir/budget"
build demo/window/main.byn "$dir/window"
build demo/bidi-caret/main.byn "$dir/bidi-caret"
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

sha=$(git rev-parse --short HEAD)
dirty=false
[[ -z $(git status --porcelain -- src tools demo driver scripts) ]] || dirty=true
out=budget/$(date +%F)-$sha.json
{
  echo "{"
  echo "  \"machine\": \"$(sysctl -n hw.model)\","
  echo "  \"cpu\": \"$(sysctl -n machdep.cpu.brand_string)\","
  echo "  \"macos\": \"$(sw_vers -productVersion) ($(sw_vers -buildVersion))\","
  echo "  \"commit\": \"$sha\","
  echo "  \"uncommitted_changes\": $dirty,"
  echo "  \"bayan\": \"$("$bayan" --version 2>&1 | head -1)\","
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
