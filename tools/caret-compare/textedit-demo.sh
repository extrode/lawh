#!/usr/bin/env bash
# what: Drives TextEdit slowly to show where macOS draws the caret in mixed English and Arabic text, one step per
#       Enter, narrated in this terminal. For the owner to watch (2026-12-19). Uses the screen and the keyboard:
#       run only when the owner says so. Needs Accessibility access for the terminal (System Settings > Privacy).
# Usage: bash tools/caret-compare/textedit-demo.sh [--auto SECONDS]
set -euo pipefail
auto=""
[ "${1:-}" = "--auto" ] && auto=${2:-2}

say() { printf '\n\033[1m%s\033[0m\n' "$1"; }
pause() {
  if [ -n "$auto" ]; then sleep "$auto"; else read -r -p "  (Enter for the next step) " _; fi
}
osa() { osascript -e "$1" >/dev/null; }
# A TextEdit window at 64 pt, holding $1, caret at the start.
show() {
  osa 'tell application "TextEdit" to activate'
  osa 'tell application "TextEdit" to make new document'
  osa "tell application \"TextEdit\" to set text of document 1 to \"$1\""
  osa 'tell application "TextEdit" to set size of text of document 1 to 64'
  osa 'tell application "System Events" to key code 126 using {command down}'                       # ⌘↑: start
}
key() {  # key code, optional modifiers ("command down"), label
  if [ -n "${2:-}" ]; then
    osa "tell application \"System Events\" to key code $1 using {$2}"
  else
    osa "tell application \"System Events\" to key code $1"
  fi
}
right() { key 124 "" ; }
left()  { key 123 "" ; }

say "1. «ab سلام»: English, then Arabic. The text's end is after the last Arabic letter, which is drawn at the LEFT of the Arabic word."
show "ab سلام"
pause
say "   ⌘→ (end of line). Watch where the caret lands: mid-line at the Arabic word's left edge, or at the right end?"
key 124 "command down"; pause
say "   ← once, then → once: does the caret jump across the word at the boundary?"
left; pause; right; pause

say "2. «ab سلام cd»: walk → one step at a time across the boundary into the Arabic and out of it."
show "ab سلام cd"
pause
for i in 1 2 3 4 5 6 7 8 9 10; do
  say "   → press $i"; right; pause
done

say "3. «سلام ab»: an Arabic paragraph that ends in English. Start, then end."
show "سلام ab"
pause
say "   ⌘→ then ⌘←: which edge is the start in an Arabic paragraph?"
key 124 "command down"; pause
key 123 "command down"; pause

say "4. Two carets? At a direction boundary macOS may draw a full caret and a short one. Look closely at step 2's presses 3 and 8."
say "Done. Close the TextEdit windows without saving."
