#!/usr/bin/env bash
# what: bidi/emoji visual check: opens a file in each editor through play.sh, waits, and screenshots the editor's
#       front window (AX position/size + screencapture -R) to $R/bench/shots/<editor>-<file>.png for judging by eye
#       (Arabic joined and right-to-left within the line, digits and brackets placed per UBA, ZWJ emoji as one glyph).
# use:  bidi-shots.sh [file] [editor ...]   # default bidi-ar-en.txt; editors: midad zed vscode sublime textedit
set -uo pipefail
R="${R:-$HOME/Developer/extrode.com/research/editors}"; here="$(cd "$(dirname "$0")" && pwd)"
f="${1:-bidi-ar-en.txt}"; [ $# -gt 0 ] && shift
editors=("$@"); [ ${#editors[@]} -eq 0 ] && editors=(midad zed vscode sublime textedit)
mkdir -p "$R/bench/shots"
proc() { case $1 in midad) echo midad;; zed) echo "Zed Mini";; vscode) echo Code;; sublime) echo "Sublime Text";; textedit) echo TextEdit;; esac; }
for e in "${editors[@]}"; do
  "$here/play.sh" "$f" "$e"; sleep 4
  p=$(proc $e)
  b=$(osascript -e "tell application \"System Events\" to tell process \"$p\" to set frontmost to true" \
      -e "delay 0.5" \
      -e "tell application \"System Events\" to tell process \"$p\" to get {position, size} of front window" 2>/dev/null | tr -d ' ')
  [ -n "$b" ] && screencapture -x -R"$b" "$R/bench/shots/$e-${f%.*}.png" && echo "$R/bench/shots/$e-${f%.*}.png" || echo "$e: no window"
done
