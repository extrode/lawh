#!/usr/bin/env bash
# what: the side-by-side launcher: opens one test file in each editor candidate so they can be tried by hand.
#       Installed as ~/Developer/extrode.com/research/editors/play.sh by `play.sh --install`. Editors: midad (Lawh), zed (source
#       build if done, else Zed Mini.app), vscode (Monaco's editor core), codemirror (CM6 harness in the browser),
#       helix (Terminal), lapce (source build), sublime, textedit (NSTextView/TextKit 2), xi (no front end: prints a note).
# use:  play.sh [file] [editor ...]     # file: a name in $R/files (default ts-100k.ts) or a path; editors default to all
#       play.sh --list                  # the test files;   play.sh --install   # copy itself to $R/play.sh
set -uo pipefail
R="${R:-$HOME/Developer/extrode.com/research/editors}"
case "${1:-}" in
  --install) cp "$0" "$R/play.sh"; chmod +x "$R/play.sh"; echo "installed $R/play.sh"; exit 0 ;;
  --list) ls -la "$R/files"; exit 0 ;;
esac
f="${1:-ts-100k.ts}"; [ $# -gt 0 ] && shift
[ -f "$f" ] || f="$R/files/$f"
[ -f "$f" ] || { echo "no such file: $f (play.sh --list)"; exit 2; }
editors=("$@"); [ ${#editors[@]} -eq 0 ] && editors=(midad zed vscode codemirror helix lapce sublime textedit)
for e in "${editors[@]}"; do
  case $e in
    midad)   ( "$R/midad/bin/midad" --code "$f" >/dev/null 2>&1 & ) ;;
    zed)     z="$R/zed/src/target/release/zed"
             if [ -x "$z" ]; then ( "$z" "$f" >/dev/null 2>&1 & ); else open -na "Zed Mini" "$f"; fi ;;
    vscode)  open -na "Visual Studio Code" --args --new-window "$f" ;;
    codemirror)
             pgrep -f "http.server 8766" >/dev/null || ( cd / && python3 -I -m http.server 8766 --bind 127.0.0.1 -d "$R/codemirror/app" >/dev/null 2>&1 & )
             ln -sfn "$(dirname "$f")" "$R/codemirror/app/play-files"; sleep 0.5
             open "http://127.0.0.1:8766/index.html?file=../play-files/$(basename "$f")" ;;
    helix)   hx="$R/helix/src/target/release/hx"
             [ -x "$hx" ] && osascript -e "tell application \"Terminal\" to do script \"HELIX_RUNTIME='$R/helix/src/runtime' '$hx' '$f'\"" >/dev/null \
               || echo "helix: not built ($hx)" ;;
    lapce)   l="$R/lapce/src/target/release/lapce"; [ -x "$l" ] && ( "$l" "$f" >/dev/null 2>&1 & ) || echo "lapce: not built ($l)" ;;
    sublime) open -na "Sublime Text" --args "$f" ;;
    textedit) open -na TextEdit "$f" ;;
    xi)      echo "xi-editor: core only, no maintained front end; read $R/xi-editor/src/rust/rope (see doc 014)" ;;
    *) echo "unknown editor: $e" ;;
  esac
done
