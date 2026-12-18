#!/usr/bin/env bash
# what: round-2 editor actions and correctness checks, one editor x one case per call (wrap in with-screen.sh).
#       Opens a scratch copy of the case's file, drives it with actprobe (keys posted as HID events, timing from
#       ScreenCaptureKit frame display times), saves where the check reads the file back, and prints one TSV row:
#       act <editor> <case> <load> <result...>. Cases:
#         search-200m    find NEEDLE-AT-THE-END in big-200m.txt: ms from the first typed key of the needle to the
#                        last changed frame (includes ~0.6 s of typing the 17 keys, the same for every editor)
#         replace-200m   replace all WARN with WRN in big-200m.txt (~460k matches): ms from the replace-all key to
#                        the last changed frame (midad, sublime, vscode, zed: the editors with a known key flow)
#         cursors-1000   select all 1000 "foo" in words-1000.txt, type x (1000 edits; ms to last frame), type 9 more
#                        (10k edits), save and count the lines changed; then ⌘Z once (ms), save, count what undid
#         scroll-fling / scroll-drag   on log-10m.log: frame intervals while scrolling (p50 p95 max frames hitches hz)
#         memory-edit    10 minutes of scripted editing in ts-100k.ts (type, newline, undo, paste, select-all-matches
#                        off), then the process tree's footprint; also before
#         zwj            zwj.txt: → → | on line 1 and ⌫ after the family on line 2; prints both lines as saved
#         bidi           bidi-caret.txt: 6 × → then |, and 6 × ⇧→ then #; prints the two lines as saved
#         crlf           crlf-100k.ts: type x⏎ at the start, save; prints bare-LF and CRLF counts
#         ime            Japanese Romaji: type nihongo, Space, Return at the start, save; prints line 1
#         ax             actprobe axdump of the window (VoiceOver's view)
# use:  bash scripts/with-screen.sh scripts/research/editor-bench/r2-act.sh zed search-200m
set -uo pipefail
e=$1 case=$2
. "$(dirname "$0")/r2-lib.sh"
load=$(sysctl -n vm.loadavg | awk '{print $2}')
case $case in
  search-200m|replace-200m) fn=big-200m.txt ;; cursors-1000) fn=words-1000.txt ;; scroll-*) fn=log-10m.log ;;
  memory-edit) fn=ts-100k.ts ;; zwj) fn=zwj.txt ;; bidi) fn=bidi-caret.txt ;; crlf) fn=crlf-100k.ts ;;
  ime) fn=ts-100k.ts ;; ax) fn=bidi-ar-en.txt ;; *) echo "unknown case $case" >&2; exit 2 ;;
esac
d=/tmp/r2-act/$e; rm -rf $d; mkdir -p $d
case $fn in big-200m.txt|log-10m.log) ln -s "$F/$fn" $d/$fn ;; *) cp "$F/$fn" $d/ ;; esac
[ $case = replace-200m ] && { rm $d/$fn; cp "$F/$fn" $d/; }
f=$d/$fn
profiles; fair_on; trap 'quit; fair_off; "$B/actprobe" ime off >/dev/null 2>&1' EXIT
quit; t0=$(now_ms); owner=$(launch "$f")
read -r win pid < <("$B/winwait" "$owner" "$t0" 60) || true
[ "${win:-timeout}" = timeout ] && { printf 'act\t%s\t%s\tload=%s\twindow timeout\n' $e $case $load; exit 0; }
# wait for the open to settle (tree CPU quiet), 30 s cap, so the action is not timed against loading
quiet=0; last=$(cpu_ms $pid); for i in $(seq 1 120); do sleep 0.25; c=$(cpu_ms $pid); [ $((c-last)) -lt 40 ] && quiet=$((quiet+1)) || quiet=0; last=$c; [ $quiet -ge 4 ] && break; done
k() { "$B/actprobe" keys $pid "$@"; }
sel_all() { case $e in sublime|midad) echo ctrl+cmd+g ;; *) echo cmd+shift+l ;; esac; }
save() { k cmd+s sleep:800 >/dev/null; sleep 0.5; }
out() { printf 'act\t%s\t%s\tload=%s\t%s\n' $e $case $load "$*"; }
case $case in
  search-200m) out "$(k cmd+f sleep:500 mark text:NEEDLE-AT-THE-END enter)" ;;
  replace-200m)
    case $e in
      midad)   r=$(k cmd+f sleep:300 text:WARN enter sleep:2000 esc cmd+alt+f sleep:300 text:WRN mark cmd+enter) ;;
      sublime) r=$(k cmd+alt+f sleep:400 text:WARN tab text:WRN mark ctrl+alt+enter) ;;
      vscode)  r=$(k cmd+alt+f sleep:400 text:WARN sleep:2000 tab text:WRN mark cmd+alt+enter) ;;
      zed)     r=$(k cmd+alt+f sleep:400 text:WARN sleep:2000 tab text:WRN mark cmd+enter) ;;
      *)       out "skipped: no known replace-all key flow"; exit 0 ;;
    esac
    save; out "$r	WRN_lines_in_first_1MB=$(head -c 1000000 $f | grep -c WRN)" ;;
  cursors-1000)
    a=$(k cmd+up sleep:200 alt+shift+right sleep:200 "$(sel_all)" sleep:1500 mark x)
    k text:yyyyyyyyy sleep:500 >/dev/null; save; n1=$(grep -c '^xyyyyyyyyy bar' $f)
    u=$(k mark cmd+z); save; n2=$(grep -c '^xyyyyyyyyy bar' $f); n3=$(grep -c '^foo bar' $f)
    out "type_first_last_frames=$a	cursors_effective=$n1	undo_first_last_frames=$u	after_undo_full=$n2 restored=$n3" ;;
  scroll-fling) out "$("$B/actprobe" scroll $pid fling)" ;;
  scroll-drag)  out "$("$B/actprobe" scroll $pid drag)" ;;
  memory-edit)
    fp() { local s=0; for p in $(tree $pid); do v=$(footprint -p $p 2>/dev/null | awk '/Footprint:/ { v=$(NF-5); u=$(NF-4); if (u=="MB") v*=1024; if (u=="GB") v*=1048576; print v; exit }'); v=${v%.*}; s=$((s+${v:-0})); done; echo $((s/1024)); }
    m0=$(fp); end=$(( $(date +%s) + 600 ))
    while [ $(date +%s) -lt $end ]; do
      k text:"const x = foo(bar, 42); // edit" enter cmd+z cmd+z down down text:"let y = 1;" enter alt+shift+left cmd+c cmd+v pgdn >/dev/null
    done
    out "footprint_before_mb=$m0	after_10min_mb=$(fp)" ;;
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
    k cmd+up >/dev/null; "$B/actprobe" ime on >/dev/null; sleep 0.5
    k text:nihongo sleep:400 space sleep:600 enter sleep:400 >/dev/null; "$B/actprobe" ime off >/dev/null; save
    out "$(head -1 $f | cut -c1-40)" ;;
  ax) k cmd+up >/dev/null; out "$("$B/actprobe" axdump $pid | paste -sd' ' -)" ;;
esac
