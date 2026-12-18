#!/usr/bin/env bash
# what: round-2 editor bench, one editor x one case per call (so it can be wrapped in scripts/with-screen.sh and others
#       get the screen between calls). Modes:
#         open <editor> <file> [reps=5]  quit, launch on the file, time window (winwait) and settled (tree CPU < 40 ms
#                                        per 250 ms, 3 in a row, 20 s cap), footprint, idle CPU over 5 s once settled.
#                                        Run 0 is the cold run, kept with run=0; runs 1..reps are warm.
#         type <editor> <file> [n=30]    open a scratch copy, wait 3 s, typeprobe (screen-side latency), quit.
#       Prints TSV rows: mode editor file run window_ms settled_ms footprint_mb idle_cpu_pct title | type rows.
#       Each editor runs with an isolated profile under /tmp/r2-prof where the app allows it (VS Code, Zed), set to
#       Menlo 13; the settings each one ran with are in docs/architecture/014 and the ledger rows.
# use:  bash scripts/with-screen.sh scripts/research/editor-bench/r2-bench.sh open zed ts-100k.ts 5
set -uo pipefail
R="${R:-$HOME/Developer/research/editors}"; A="$R/apps"; F="$R/files"; B="$R/bench/bin"
MIDAD="${MIDAD:-/tmp/midad-r2/prefix/bin/midad}"; P=/tmp/r2-prof
mode=$1 e=$2 fn=$3; reps=${4:-5}
now_ms() { python3 -c 'import time;print(int(time.time()*1000))'; }
tree() { local p=$1; echo $p; for c in $(pgrep -P $p); do tree $c; done; }
cpu_ms() { ps -o time= -p "$(tree $1 | paste -sd, -)" 2>/dev/null | awk -F'[:.]' '{ if (NF==3) t+=($1*60+$2)*1000+$3*10; else t+=(($1*60+$2)*60+$3)*1000+$4*10 } END { print t+0 }'; }
profiles() {
  mkdir -p $P/vscode/User $P/zed/config
  cat > $P/vscode/User/settings.json <<'J'
{"editor.fontFamily":"Menlo","editor.fontSize":13,"workbench.colorTheme":"Default Light Modern","telemetry.telemetryLevel":"off",
 "workbench.startupEditor":"none","security.workspace.trust.enabled":false,"update.mode":"none","extensions.autoCheckUpdates":false,
 "workbench.enableExperiments":false,"window.restoreWindows":"none","files.hotExit":"off","editor.minimap.enabled":true}
J
  local z='{"buffer_font_family":"Menlo","buffer_font_size":13,"theme":"One Light","telemetry":{"diagnostics":false,"metrics":false},"auto_update":false,"restore_on_startup":"none","session":{"restore_unsaved_buffers":false}}'
  echo "$z" > $P/zed/config/settings.json; echo "$z" > $P/zed/settings.json
}
launch() { local f=$1; case $e in   # echoes the window owner name for winwait
  midad)    ( "$MIDAD" "$f" >/dev/null 2>&1 & ); echo midad ;;
  zed)      ( "$A/Zed.app/Contents/MacOS/zed" --user-data-dir $P/zed "$f" >/dev/null 2>&1 & ); echo Zed ;;
  vscode)   open -na "Visual Studio Code" --args --user-data-dir $P/vscode --extensions-dir $P/vscode-ext --disable-extensions --new-window "$f"; echo Code ;;
  sublime)  open -na "Sublime Text" --args "$f"; echo "Sublime Text" ;;
  textedit) open -na TextEdit "$f"; echo TextEdit ;;
  coteditor) open -na "$A/CotEditor.app" "$f"; echo CotEditor ;;
  lapce)    ( "$A/Lapce.app/Contents/MacOS/lapce" "$f" >/dev/null 2>&1 & ); echo Lapce ;;
  xcode)    open -na Xcode "$f"; echo Xcode ;;
  rhun)     open -na /Applications/rhun.app "$f"; echo rhun ;;
  esac; }
quit() { case $e in
  midad) pkill -x midad ;; zed) pkill -f "$A/Zed.app" ;; vscode) pkill -f "$P/vscode" ;;
  sublime) pkill -x sublime_text; pkill -f plugin_host ;; textedit) pkill -x TextEdit ;; coteditor) pkill -x CotEditor ;;
  lapce) pkill -f "Lapce.app" ;; xcode) pkill -x Xcode ;; rhun) pkill -f rhun.app ;; esac; sleep 1.5; }
profiles
load=$(sysctl -n vm.loadavg | awk '{print $2}')
case $mode in
open)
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
  done; quit ;;
type)
  d=/tmp/r2-type/$e; rm -rf $d; mkdir -p $d; cp "$F/$fn" $d/
  quit; t0=$(now_ms); owner=$(launch "$d/$fn")
  read -r win pid < <("$B/winwait" "$owner" "$t0" 60) || true
  sleep 3
  printf 'type\t%s\t%s\tload=%s\t' $e $fn "$load"; "$B/typeprobe" $pid $reps | tail -1
  quit ;;
esac
