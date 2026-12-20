#!/usr/bin/env bash
# what: round-2 editor bench, one editor x one case per call (so it can be wrapped in scripts/with-screen.sh and others
#       get the screen between calls). Modes:
#         open <editor> <file> [reps=5]  quit, launch on the file, time window (winwait) and settled (tree CPU < 40 ms
#                                        per 250 ms, 3 in a row, 20 s cap), footprint, idle CPU over 5 s once settled.
#                                        Run 0 is the cold run, kept with run=0; runs 1..reps are warm.
#         type <editor> <file> [n=20]    open a scratch copy, wait until loaded (settle_wait), typeprobe, quit.
#       Prints TSV rows: mode editor file run window_ms settled_ms footprint_mb idle_cpu_pct title | type rows.
#       Fairness: every editor is set to Menlo 13 where it can be. VS Code and Zed run on isolated profiles under
#       /tmp/r2-prof; Sublime, CotEditor, rhun and Lapce read the user's own settings, so those are backed up to
#       $R/settings-backup, set to Menlo 13 for the call, and restored on exit (trap), inside the same screen lock.
#       Midad (15 pt, built in) and TextEdit (plain-text default font) have no setting and run as they are.
#       Editors launched from a binary are matched by PID (winwait pid=N), the rest by owner name.
# use:  bash scripts/with-screen.sh scripts/research/editor-bench/r2-bench.sh open zed ts-100k.ts 5
set -uo pipefail
mode=$1 e=$2 fn=$3; reps=${4:-}
. "$(dirname "$0")/r2-lib.sh"
profiles; fair_on; trap 'quit; fair_off' EXIT
load=$(sysctl -n vm.loadavg | awk '{print $2}')
case $mode in
open)
  reps=${reps:-5}
  for run in $(seq 0 $reps); do
    quit; t0=$(now_ms); owner=$(launch "$F/$fn")
    read -r win pid < <("$B/winwait" "$owner" "$t0" 60) || true
    [ "$win" = timeout ] && { printf 'open\t%s\t%s\t%s\ttimeout\n' $e $fn $run; continue; }
    quiet=0; last=$(cpu_ms $pid); settled=">20000"
    for i in $(seq 1 80); do sleep 0.25; c=$(cpu_ms $pid); d=$((c-last)); last=$c
      if [ $d -lt 40 ]; then quiet=$((quiet+1)); else quiet=0; fi
      if [ $quiet -ge 3 ]; then settled=$(( $(now_ms) - t0 - 750 )); break; fi; done
    fp=0; for p in $(tree $pid); do k=$(footprint -p $p 2>/dev/null | awk '/Footprint:/ { v=$(NF-5); u=$(NF-4); if (u=="MB") v*=1024; if (u=="GB") v*=1048576; print v; exit }'); k=${k%.*}; fp=$((fp+${k:-0})); done
    idle=-; if [ $run = $reps ]; then c0=$(cpu_ms $pid); sleep 5; idle=$(( ($(cpu_ms $pid) - c0) / 50 )); fi   # percent of one core, last run only
    title=$(osascript -e "tell application \"System Events\" to get name of windows of (first process whose unix id is $pid)" 2>/dev/null | tr '\t' ' ' | cut -c1-50)
    printf 'open\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\tload=%s\n' $e $fn $run "$win" "$settled" $((fp/1024)) "$idle" "$title" "$load"
  done ;;
type)
  d=/tmp/r2-type/$e/$(date +%s); mkdir -p $d; cp "$F/$fn" $d/   # a fresh path per run: no restored tab of the same file
  quit; t0=$(now_ms); owner=$(launch "$d/$fn")
  read -r win pid < <("$B/winwait" "$owner" "$t0" 60) || true
  [ "$e" = helix ] && pid=$(pgrep -f "Ghostty.app/Contents/MacOS/ghostty --config-default-files=false" | head -1)
  [ -z "${pid:-}" ] && { printf 'type\t%s\t%s\tload=%s\tno window within 60 s\n' $e $fn "$load"; exit 0; }
  waited=$(settle_wait $pid); dismiss $pid
  # Lapce can leave the keyboard in its terminal panel: click into the text, then go to the document's start
  [ "$e" = lapce ] && { "$B/actprobe" keys $pid click:0.5,0.3 sleep:300 cmd+up >/dev/null; sleep 0.5; }
  [ "$e" = helix ] && "$B/actprobe" keys $pid i >/dev/null && sleep 0.5   # insert mode
  printf 'type\t%s\t%s\tload=%s\t' $e $fn "$load"; { echo "== $e $fn $(date +%T) settle_wait=${waited}ms"; "$B/typeprobe" $pid ${reps:-20}; } | tee -a "$R/bench/results/r2-type-samples.log" | tail -1; shots "type-$e-$fn" ;;
esac
