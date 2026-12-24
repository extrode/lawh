#!/usr/bin/env bash
# what: cold-open benchmark of the native/installed editors on the research test files. Per (editor, file): quits the
#       editor, launches it on the file, times (1) the first on-screen window >= 200x200 (winwait) and (2) "settled":
#       the editor's process tree burns < 40 ms CPU in a 250 ms window, 3 windows in a row (load, tokenize, first
#       paint done). Then reads the footprint (sum over the tree, `footprint`) and the main process's peak
#       (`vmmap --summary`, "Physical footprint (peak)") and the window titles (AX), to check the file opened. Prints a TSV row per run, appends it to results/open.tsv.
# use:  open-bench.sh [editor ...]          # editors: vscode zed sublime textedit midad helix lapce (default: all found)
#       FILES="ts-100k.ts log-10m.log" open-bench.sh midad   # a subset of files (names in $R/files)
#       R=~/Developer/extrode.com/research/editors (override with R=...). Needs winwait built: swiftc -O winwait.swift -o $R/bench/bin/winwait
set -uo pipefail
R="${R:-$HOME/Developer/extrode.com/research/editors}"
F="$R/files"; OUT="$R/bench/results"; mkdir -p "$OUT"
FILES="${FILES:-ts-100k.ts log-10m.log one-line-1m.json bidi-ar-en.txt emoji.txt big-200m.txt}"
editors=("$@"); [ ${#editors[@]} -eq 0 ] && editors=(vscode zed sublime textedit midad helix lapce)
now_ms() { python3 -c 'import time;print(int(time.time()*1000))'; }
tree() { local p=$1; echo $p; for c in $(pgrep -P $p); do tree $c; done; }
cpu_ms() { # total cputime (ms) of a pid tree
  ps -o time= -p "$(tree $1 | paste -sd, -)" 2>/dev/null | awk -F'[:.]' '{ if (NF==3) t+=($1*60+$2)*1000+$3*10; else t+=(($1*60+$2)*60+$3)*1000+$4*10 } END { print t+0 }'; }
launch() { # editor file -> launches; echo owner name for winwait
  local e=$1 f=$2
  case $e in
    vscode)   open -na "Visual Studio Code" --args --new-window --disable-extensions "$f"; echo Code ;;
    zed)      open -na "Zed Mini" "$f"; echo "Zed Mini" ;;
    sublime)  open -na "Sublime Text" --args "$f"; echo "Sublime Text" ;;
    textedit) open -na TextEdit "$f"; echo TextEdit ;;
    midad)    ( "$R/midad/bin/midad" "$f" >/dev/null 2>&1 & ); echo midad ;;
    lapce)    ( "$R/lapce/src/target/release/lapce" "$f" >/dev/null 2>&1 & ); echo lapce ;;
    helix)    open -na Terminal --args; echo "" ;;  # terminal editor: see note in the doc; not timed here
  esac; }
quit() { case $1 in
    vscode) pkill -x Code; pkill -f "Visual Studio Code.app" ;; zed) pkill -x "Zed Mini" ;;
    sublime) pkill -x sublime_text; pkill -f plugin_host ;; textedit) pkill -x TextEdit ;;
    midad) pkill -x midad ;; lapce) pkill -x lapce ;; esac; sleep 1.5; }
avail() { case $1 in
    vscode) [ -d "/Applications/Visual Studio Code.app" ] ;; zed) [ -d "/Applications/Zed Mini.app" ] ;;
    sublime) [ -d "/Applications/Sublime Text.app" ] ;; textedit) true ;;
    midad) [ -x "$R/midad/bin/midad" ] ;; lapce) [ -x "$R/lapce/src/target/release/lapce" ] ;; *) false ;; esac; }
printf 'editor\tfile\twindow_ms\tsettled_ms\tfootprint_mb\tpeak_mb\ttitle\n'
for e in "${editors[@]}"; do
  avail $e || { echo "skip $e (not installed/built)" >&2; continue; }
  for fn in $FILES; do
    quit $e
    t0=$(now_ms); owner=$(launch $e "$F/$fn")
    read -r win pid < <("$R/bench/bin/winwait" "$owner" "$t0" 90) || true
    [ "$win" = timeout ] && { printf '%s\t%s\ttimeout\n' $e $fn; continue; }
    # settle: 3 consecutive 250 ms windows with < 20 ms CPU in the whole tree, max 30 s
    quiet=0; last=$(cpu_ms $pid); settled=""
    for i in $(seq 1 120); do
      sleep 0.25; c=$(cpu_ms $pid); d=$((c-last)); last=$c
      if [ $d -lt 40 ]; then quiet=$((quiet+1)); else quiet=0; fi
      if [ $quiet -ge 3 ]; then settled=$(( $(now_ms) - t0 - 750 )); break; fi
    done
    fp=0; for p in $(tree $pid); do k=$(footprint -p $p 2>/dev/null | awk '/Footprint:/ { v=$(NF-5); u=$(NF-4); if (u=="MB") v*=1024; if (u=="GB") v*=1048576; print v; exit }'); k=${k%.*}; fp=$((fp+${k:-0})); done
    peak=$(vmmap --summary $pid 2>/dev/null | awk '/Physical footprint \(peak\)/ { v=$4; u=substr(v,length(v)); v=substr(v,1,length(v)-1); if (u=="G") v*=1024; if (u=="K") v/=1024; print int(v) }')
    # window title through AX, to check the file really opened (not a prompt or a restored workspace)
    title=$(osascript -e "tell application \"System Events\" to get name of windows of (first process whose unix id is $pid)" 2>/dev/null | tr '\t' ' ' | cut -c1-60)
    row=$(printf '%s\t%s\t%s\t%s\t%s\t%s\t%s' $e $fn "$win" "${settled:-'>30000'}" $((fp/1024)) "${peak:-?}" "$title")
    echo "$row"; echo "$row	$(date +%F)" >> "$OUT/open.tsv"
  done
  quit $e
done
