#!/usr/bin/env bash
# what: shared by r2-bench.sh and r2-act.sh: paths, the per-editor launch/quit table, isolated profiles, and the
#       Menlo-13 fairness settings with backup and restore of the user's own (fair_on / fair_off). Sourced, not run.
# use:  e=<editor>; . "$(dirname "$0")/r2-lib.sh"
R="${R:-$HOME/Developer/extrode.com/research/editors}"; A="$R/apps"; F="$R/files"; B="$R/bench/bin"
MIDAD="${MIDAD:-/tmp/midad-r2/prefix/bin/midad}"; P=/tmp/r2-prof
now_ms() { python3 -c 'import time;print(int(time.time()*1000))'; }
tree() { local p=$1; echo $p; for c in $(pgrep -P $p); do tree $c; done; }
cpu_ms() { ps -o time= -p "$(tree $1 | paste -sd, -)" 2>/dev/null | awk -F'[:.]' '{ if (NF==3) t+=($1*60+$2)*1000+$3*10; else t+=(($1*60+$2)*60+$3)*1000+$4*10 } END { print t+0 }'; }
SUB="$HOME/Library/Application Support/Sublime Text/Packages/User/Preferences.sublime-settings"
SUBSAFE="$HOME/Library/Application Support/Sublime Text (Safe Mode)/Packages/User"
RHUN="$HOME/.config/rhun/config"; LAPCE="$HOME/Library/Application Support/dev.lapce.Lapce-Stable/settings.toml"
BK="$R/settings-backup"
profiles() {
  mkdir -p $P/vscode/User $P/zed/config
  cat > $P/vscode/User/settings.json <<'J'
{"editor.fontFamily":"Menlo","editor.fontSize":13,"workbench.colorTheme":"Default Light Modern","telemetry.telemetryLevel":"off",
 "workbench.startupEditor":"none","security.workspace.trust.enabled":false,"update.mode":"none","extensions.autoCheckUpdates":false,
 "workbench.enableExperiments":false,"window.restoreWindows":"none","files.hotExit":"off","editor.minimap.enabled":true,"editor.cursorBlinking":"solid"}
J
  local z='{"buffer_font_family":"Menlo","buffer_font_size":13,"theme":"One Light","telemetry":{"diagnostics":false,"metrics":false},"auto_update":false,"restore_on_startup":"none","session":{"restore_unsaved_buffers":false,"trust_all_worktrees":true}}'
  echo "$z" > $P/zed/config/settings.json; echo "$z" > $P/zed/settings.json
}
fair_on() { mkdir -p "$BK"; case $e in   # back up the user's settings once (never overwrite a backup), then set Menlo 13
  sublime) # --safe-mode: Sublime's own clean profile (no session, no packages); the user's settings are not touched
           mkdir -p "$SUBSAFE"; printf '{\n\t"font_face": "Menlo",\n\t"font_size": 13,\n\t"hot_exit": "disabled",\n\t"remember_open_files": false,\n}\n' > "$SUBSAFE/Preferences.sublime-settings" ;;
  coteditor) [ -f "$BK/coteditor.plist" ] || defaults export com.coteditor.CotEditor "$BK/coteditor.plist"
           defaults write com.coteditor.CotEditor monospacedFont -data "$($B/cotfont)"; defaults write com.coteditor.CotEditor fontType -int 1
           defaults write com.coteditor.CotEditor font -data "$($B/cotfont)" ;;
  rhun)    [ -f "$BK/rhun.config" ] || cp "$RHUN" "$BK/rhun.config"
           awk '/^\[editor\]/{s=1} /^\[/{if($0!="[editor]")s=0} s&&/^font_size =/{print "font_size = 13";next} s&&/^font =/{print "font = Menlo";next} {print}' "$BK/rhun.config" > "$RHUN" ;;
  lapce)   [ -f "$BK/lapce.toml" ] || cp "$LAPCE" "$BK/lapce.toml"
           printf '[editor]\nfont-family = "Menlo"\nfont-size = 13\n' > "$LAPCE" ;;
  esac; }
fair_off() { case $e in
  sublime) [ -f "$BK/sublime.json" ] && cp "$BK/sublime.json" "$SUB" ;;   # only for a backup an earlier version made
  coteditor) [ -f "$BK/coteditor.plist" ] && { defaults delete com.coteditor.CotEditor monospacedFont 2>/dev/null; defaults delete com.coteditor.CotEditor fontType 2>/dev/null; defaults delete com.coteditor.CotEditor font 2>/dev/null; defaults import com.coteditor.CotEditor "$BK/coteditor.plist"; } ;;
  rhun)    [ -f "$BK/rhun.config" ] && cp "$BK/rhun.config" "$RHUN" ;;
  lapce)   [ -f "$BK/lapce.toml" ] && cp "$BK/lapce.toml" "$LAPCE" ;;
  esac; }
launch() { local f=$1; case $e in   # echoes the window owner for winwait: a name or pid=N
  midad)    "$MIDAD" "$f" >/dev/null 2>&1 & echo pid=$! ;;
  zed)      "$A/Zed.app/Contents/MacOS/zed" --user-data-dir $P/zed "$f" >/dev/null 2>&1 & echo pid=$! ;;
  vscode)   "/Applications/Visual Studio Code.app/Contents/MacOS/Code" --user-data-dir $P/vscode --extensions-dir $P/vscode-ext \
              --disable-extensions --new-window "$f" >/dev/null 2>&1 & echo pid=$! ;;
  sublime)  "/Applications/Sublime Text.app/Contents/MacOS/sublime_text" --safe-mode "$f" >/dev/null 2>&1 & echo "Sublime Text" ;;
  textedit) open -na TextEdit "$f"; echo TextEdit ;;
  coteditor) open -na "$A/CotEditor.app" "$f"; echo CotEditor ;;
  lapce)    "$A/Lapce.app/Contents/MacOS/lapce" "$f" >/dev/null 2>&1 & echo Lapce ;;   # it re-launches itself: match by name
  xcode)    open -na Xcode "$f"; echo Xcode ;;
  rhun)     open -na /Applications/rhun.app "$f"; echo rhun ;;
  helix)    /Applications/Ghostty.app/Contents/MacOS/ghostty --config-default-files=false --font-family=Menlo --font-size=13 \
              --window-padding-x=0 --window-padding-y=0 --cursor-style-blink=false \
              -e "$A/helix/helix-25.07.1-aarch64-macos/hx" "$f" >/dev/null 2>&1 & echo pid=$! ;;
  esac; }
quit() { case $e in
  midad) pkill -x midad ;; zed) pkill -f "$A/Zed.app" ;; vscode) pkill -9 -f "MacOS/Code --user-data-dir $P/vscode"; pkill -9 -f "user-data-dir=$P/vscode" ;;
  sublime) pkill -x sublime_text; pkill -f plugin_host ;; textedit) pkill -x TextEdit ;; coteditor) pkill -x CotEditor ;;
  lapce) pkill -f "Lapce.app" ;; xcode) pkill -x Xcode ;; rhun) pkill -f rhun.app ;;
  helix) pkill -f "helix-25.07.1-aarch64-macos/hx"; pkill -f "Ghostty.app/Contents/MacOS/ghostty --config-default-files=false" ;; esac; sleep 1.5; }
shots() { # screenshots of every display after a run, to see where the keys went: $R/bench/shots/r2/<tag>-<n>.png
  local dir="$R/bench/shots/r2"; mkdir -p "$dir"; screencapture -x "$dir/$1-1.png" "$dir/$1-2.png" "$dir/$1-3.png" 2>/dev/null; }
settle_wait() { # wait until the editor finished loading: at least 4 s, then the process tree under 40 ms CPU per
  # 250 ms for 2 s in a row and the window title unchanged over that time; 90 s cap. Echoes the ms waited.
  local pid=$1 t0 quiet=0 last c title prev=""; t0=$(now_ms); sleep 4; last=$(cpu_ms $pid)
  for i in $(seq 1 344); do sleep 0.25; c=$(cpu_ms $pid)
    title=$(osascript -e "tell application \"System Events\" to get name of windows of (first process whose unix id is $pid)" 2>/dev/null)
    if [ $((c-last)) -lt 40 ] && [ "$title" = "$prev" ]; then quiet=$((quiet+1)); else quiet=0; fi
    last=$c; prev=$title; [ $quiet -ge 8 ] && break; done
  echo $(( $(now_ms) - t0 )); }
dismiss() { # modal notices that would eat the keys. Sublime's --safe-mode greets with "Safe Mode" (OK is the
  # default: Return closes it). CotEditor asks "Do you really want to open the file?" for big files: press its Open
  # button through AX (never a blind Return into a document), then wait for the load again.
  [ "$e" = sublime ] && { "$B/actprobe" keys $1 enter >/dev/null; sleep 0.6; }
  if [ "$e" = coteditor ]; then
    local hit; hit=$(osascript -e "tell application \"System Events\" to tell (first process whose unix id is $1)
      set n to 0
      repeat with w in windows
        try
          click button \"Open\" of sheet 1 of w
          set n to n + 1
        end try
        try
          click button \"Open\" of w
          set n to n + 1
        end try
      end repeat
      return n
    end tell" 2>/dev/null)
    [ "${hit:-0}" -gt 0 ] && settle_wait $1 >/dev/null
  fi; true; }
