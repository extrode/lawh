#!/usr/bin/env bash
# what: round-2 editor actions and correctness checks, one editor x one case per call (wrap in with-screen.sh).
#       Opens a scratch copy of the case's file, drives it with actprobe (keys posted as HID events, timing from
#       ScreenCaptureKit frame display times), saves where the check reads the file back, and prints one TSV row:
#       act <editor> <case> <load> <result...>. Cases:
#         search-200m    find NEEDLE-AT-THE-END in big-200m.txt: ms from the first typed key of the needle to the
#                        last changed frame (includes ~0.6 s of typing the 17 keys, the same for every editor)
#         replace-200m   find WARN in big-200m.txt (~460k matches; ms from Return to the last changed frame), then
#                        replace all with WRN (ms from the replace-all key, menu item or button to the last changed
#                        frame), save, count WRN in the first 1 MB. Per-editor key flows below; n/a where none exists
#         cursors-1000   select all 904 "items" in ts-100k.ts, type x (ms to the last frame), type 10 more keys
#                        (~10k edits), save and count; then ⌘Z until the file is back (≤ 4 presses, each timed)
#         scroll-fling / scroll-drag [file]   on the file (default log-10m.log), after loading settles: frame intervals while scrolling (p50 p95 max frames hitches hz)
#         memory-edit    MEM_MIN (default 10) minutes of scripted editing in ts-100k.ts (type, newline, undo, paste, select-all-matches
#                        off), then the process tree's footprint; also before
#         zwj            zwj.txt: → → | on line 1 and ⌫ after the family on line 2; prints both lines as saved
#         bidi           bidi-caret.txt: 6 × → then |, and 6 × ⇧→ then #; prints the two lines as saved
#         crlf           crlf-100k.ts: type x⏎ at the start, save; prints bare-LF and CRLF counts
#         ime            Japanese Romaji through imeprobe: nihon, Return at the start (AX before/after, marked range), save; line 1
#         bidi-walk      bidi-caret.txt: a screenshot of the window's top left after each of 13 → presses from the line
#                        start, to $R/bench/shots/r3/bidi-walk-<editor>-<n>.png (judged by eye; bidi-strip.py)
#         ax             actprobe axdump of the window (VoiceOver's view)
# use:  bash scripts/with-screen.sh scripts/research/editor-bench/r2-act.sh zed search-200m
set -uo pipefail
e=$1 case=$2 file=${3:-}
. "$(dirname "$0")/r2-lib.sh"
load=$(sysctl -n vm.loadavg | awk '{print $2}')
case $case in
  search-200m|replace-200m) fn=big-200m.txt ;; cursors-1000) fn=ts-100k.ts ;; scroll-*) fn=${file:-log-10m.log} ;;
  memory-edit) fn=ts-100k.ts ;; zwj) fn=zwj.txt ;; bidi) fn=bidi-caret.txt ;; crlf) fn=crlf-100k.ts ;;
  ime) fn=ts-100k.ts ;; ax) fn=bidi-ar-en.txt ;; bidi-walk) fn=bidi-caret.txt ;; *) echo "unknown case $case" >&2; exit 2 ;;
esac
d=/tmp/r2-act/$e; rm -rf $d; mkdir -p $d
case $fn in log-10m.log) ln -s "$F/$fn" $d/$fn ;; *) cp "$F/$fn" $d/ ;; esac
[ $case = replace-200m ] && { rm $d/$fn; cp "$F/$fn" $d/; }
f=$d/$fn
profiles; fair_on; trap 'quit; fair_off; "$B/actprobe" ime off >/dev/null 2>&1' EXIT
quit; t0=$(now_ms); owner=$(launch "$f")
read -r win pid < <("$B/winwait" "$owner" "$t0" 60) || true
[ "${win:-timeout}" = timeout ] && { printf 'act\t%s\t%s\tload=%s\twindow timeout\n' $e $case $load; exit 0; }
# wait for the open to settle (tree CPU quiet), 30 s cap, so the action is not timed against loading
waited=$(settle_wait $pid); dismiss $pid
k() { "$B/actprobe" keys $pid "$@"; }
sel_all() { case $e in sublime|midad) echo ctrl+cmd+g ;; *) echo cmd+shift+l ;; esac; }
save() { # ⌘S, then wait until the save has finished: the file's mtime changed and mtime and size held for 2 s (60 s cap)
  local m0 st prev="" same=0; m0=$(stat -f %m:%z "$f"); k cmd+s >/dev/null
  for i in $(seq 1 120); do sleep 0.5; st=$(stat -f %m:%z "$f" 2>/dev/null)
    if [ "$st" = "$prev" ] && [ "$st" != "$m0" ]; then same=$((same+1)); else same=0; fi; prev=$st; [ $same -ge 4 ] && break; done
  sleep 0.3; }
out() { printf 'act\t%s\t%s\tload=%s\t%s\tfile=%s settle_wait=%sms\n' $e $case $load "$*" $fn $waited; }
case $case in
  search-200m) out "$(k cmd+f sleep:500 mark text:NEEDLE-AT-THE-END enter)" ;;
  replace-200m)   # find WARN (time from Return to the last changed frame), then replace all with WRN (from the trigger)
    s1=$(k cmd+f sleep:600 text:WARN mark enter)
    case $e in
      midad)     r=$(k esc sleep:300 cmd+alt+f sleep:400 text:WRN mark cmd+enter) ;;
      sublime)   # ⌃⌥⏎ left WARN in place (screenshot); its panel has no AX, so click its "Replace All" button (bottom right)
                 r=$(k esc sleep:300 cmd+alt+f sleep:400 tab text:WRN mark click:0.977,0.976) ;;
      vscode)    r=$(k esc sleep:300 cmd+alt+f sleep:600 text:WRN mark cmd+alt+enter) ;;   # ⌥⌘F focuses the replace field (Tab went to Match Case)
      zed)       # the bar from the find step stays open (Tab in it focuses the editor, Escape closes it): screenshot it,
                 # then ⌘⇧H (search::ToggleReplace), WRN into the replace field, ⌘⏎ (search::ReplaceAll)
                 mkdir -p "$R/bench/shots/r3"; screencapture -x -R"$("$B/actprobe" rect $pid)" "$R/bench/shots/r3/replace-zed-bar.png"
                 r=$(k cmd+shift+h sleep:600 text:WRN mark cmd+enter) ;;
      rhun)      r=$(k esc sleep:300 cmd+h sleep:600 tab text:WRN mark cmd+alt+enter) ;;
      coteditor) r=$(k tab text:WRN sleep:300 mark menu:Find\>Replace\ All) ;;
      textedit)  k cmd+alt+f sleep:600 tab text:WRN sleep:300 >/dev/null
                 dump=$("$B/actprobe" buttons $pid); printf '== %s textedit buttons\n%s\n' "$(date +%T)" "$dump" >> "$R/bench/results/r2-ax-dumps.log"
                 b=$(printf '%s\n' "$dump" | awk -F' [|] ' '$1=="All"||$2=="All"||$1=="Replace All"||$2=="Replace All"{print ($1!="" ? $1 : $2); exit}')
                 [ -z "$b" ] && { out "find=[$s1]	no All button (dump in r2-ax-dumps.log)"; exit 0; }
                 r=$(k mark "button:$b") ;;
      *)         out "n/a"; exit 0 ;;
    esac
    # the editor's own count: its find bar / status texts through AX, 3 s and 15 s after the replace (full dump logged)
    fb=""; for w in 3 12; do sleep $w; d=$("$B/axtexts" $pid '[0-9]|[Nn]o result|[Rr]eplac|[Mm]atch|[Ff]ound|[Oo]ccurr')
      printf '== %s %s replace find bar +%ss\n%s\n' "$(date +%T)" $e $w "$d" >> "$R/bench/results/r2-ax-dumps.log"
      rc=$("$B/actprobe" rect $pid); mkdir -p "$R/bench/shots/r3"; screencapture -x -R"$rc" "$R/bench/shots/r3/replace-$e-${w}s.png"   # the status bar, by eye
      fb="$fb +${w}s: $(printf '%s\n' "$d" | grep -v '…(' | grep -iE 'result|replac|match|found|occurr|[0-9] of [0-9]|^AXStaticText: [0-9,./ ]+$' | head -4 | paste -sd'|' -)"; done
    k esc sleep:300 >/dev/null; save
    out "find=[$s1]	replace=[$r]	find_bar=[${fb# }]	WRN_lines_in_first_1MB=$(head -c 1000000 $f | grep -c WRN) of $(head -c 1000000 "$F/$fn" | grep -c WARN)" ;;
  cursors-1000)   # select every "items" in ts-100k (904), type x: ms to the last frame; then 10 more keys (~10k edits)
    total=$(grep -o '\bitems\b' $f | wc -l | tr -d ' ')
    case $e in
      textedit) out "n/a: no select-all-occurrences"; exit 0 ;;
      coteditor) # the item's exact name from the AX menu dump (logged), a submenu item as Parent>Item
        dump=$("$B/actprobe" menus $pid Find); printf '== %s coteditor Find menu\n%s\n' "$(date +%T)" "$dump" >> "$R/bench/results/r2-ax-dumps.log"
        item=$(printf '%s\n' "$dump" | awk '/^[^ ]/{top=$0} /Select All/{ if ($0 ~ /^ /) { sub(/^ +/, ""); print top ">" $0 } else print; exit }')
        [ -z "$item" ] && { out "select-all item not in the Find menu (dump in r2-ax-dumps.log)"; exit 0; }
        # Escape closes the find panel and gives the keys back to the document; the selections stay
        k cmd+f sleep:600 text:items sleep:300 "menu:Find>$item" sleep:800 esc sleep:400 >/dev/null ;;
      vscode) # ⌥Return in the find widget: "Select All Occurrences of Find Match", which also moves the keys to the editor
              # (⇧⌘L from the widget selected them but left the keys in the widget: the typed x went there)
              k cmd+f sleep:600 text:items sleep:300 alt+enter sleep:1500 >/dev/null ;;
      sublime|midad) k cmd+f sleep:600 text:items enter sleep:300 esc sleep:300 ctrl+cmd+g sleep:1500 >/dev/null ;;
      *) k cmd+f sleep:600 text:items enter sleep:300 esc sleep:300 cmd+shift+l sleep:1500 >/dev/null ;;
    esac
    a=$(k mark x); k text:yyyyyyyyyy sleep:800 >/dev/null; save
    n1=$(( total - $(grep -o '\bitems\b' $f | wc -l | tr -d ' ') ))
    # undo until the file is back (or 4 presses): each press timed from the key to its last changed frame
    u=""; for i in 1 2 3 4; do u="$u $(k mark cmd+z | cut -f2)"; save; [ "$(grep -o '\bitems\b' $f | wc -l | tr -d ' ')" = "$total" ] && break; done
    n2=$(grep -o '\bitems\b' $f | wc -l | tr -d ' ')
    out "type_first_last_frames=$a	cursors_effective=$n1 of $total	undo_last_frame_ms_per_press=${u# }	restored=$n2 of $total" ;;
  scroll-fling) out "$("$B/actprobe" scroll $pid fling)" ;;
  scroll-drag)  out "$("$B/actprobe" scroll $pid drag)" ;;
  memory-edit)
    fp() { local s=0; for p in $(tree $pid); do v=$(footprint -p $p 2>/dev/null | awk '/Footprint:/ { v=$(NF-5); u=$(NF-4); if (u=="MB") v*=1024; if (u=="GB") v*=1048576; print v; exit }'); v=${v%.*}; s=$((s+${v:-0})); done; echo $((s/1024)); }
    m0=$(fp); end=$(( $(date +%s) + ${MEM_MIN:-10} * 60 ))
    while [ $(date +%s) -lt $end ]; do
      k text:"const x = foo(bar, 42); // edit" enter cmd+z cmd+z down down text:"let y = 1;" enter alt+shift+left cmd+c cmd+v pgdn >/dev/null
    done
    out "footprint_before_mb=$m0	after_${MEM_MIN:-10}min_mb=$(fp)" ;;
  zwj)
    k cmd+up down right right bs cmd+up right right "text:|" >/dev/null; save
    out "$(python3 -I -c 'import sys;print(repr(open(sys.argv[1],encoding="utf-8").read()))' $f)" ;;
  bidi)
    k cmd+up right right right right right right "text:|" down home shift+right shift+right shift+right shift+right shift+right shift+right "text:#" >/dev/null; save
    out "$(python3 -I -c 'import sys;print(repr(open(sys.argv[1],encoding="utf-8").read()))' $f)" ;;
  crlf)
    k cmd+up text:x enter >/dev/null; save
    out "$(python3 -I -c 'import sys;b=open(sys.argv[1],"rb").read();print("crlf=%d bare_lf=%d first=%r" % (b.count(b"\r\n"), b.count(b"\n")-b.count(b"\r\n"), b[:12]))' $f)" ;;
  ime)
    # Kotoeri is selected from imeprobe.app (outside the terminal's tree, so the terminal doesn't come forward), the keys
    # and AX reads come from the terminal side; U.S. is selected back the same way and read back
    sel() { rm -f /tmp/imeprobe-sel; open -g -W -n "$B/imeprobe.app" --args select $1 /tmp/imeprobe-sel; cat /tmp/imeprobe-sel 2>/dev/null | tr -d '\n'; }
    k cmd+up >/dev/null; s_on=$(sel jp); sleep 1; k sleep:300 >/dev/null
    mkdir -p "$R/bench/shots/r3"; r=$(IMESHOT="$R/bench/shots/r3/ime-$e.png" IMERECT=$("$B/actprobe" rect $pid) "$B/imeprobe" type $pid nihon)
    s_end=$(sel us); save
    out "selected=$s_on	$r	source_end=$s_end	line1=$(head -1 $f | cut -c1-24)" ;;
  ax) k cmd+up >/dev/null; out "$("$B/actprobe" axdump $pid | paste -sd' ' -)" ;;
esac
