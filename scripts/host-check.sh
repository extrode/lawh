#!/usr/bin/env bash
# what: checks the macOS stand-in host's CoreText shaping replies (glyph order and offsets) without opening a window.
#
#   scripts/host-check.sh        # builds the host into out/demo/ and runs the shaping checks; exit 0 = all pass
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "host-check.sh: macOS only" >&2; exit 2; }
mkdir -p out/demo
xcrun swiftc -O -o out/demo/lawh-bidi-caret demo/bidi-caret/macos/main.swift >out/demo/host-check.log 2>&1 \
  || { tail -30 out/demo/host-check.log >&2; echo "host-check.sh: swiftc failed" >&2; exit 1; }

fail=0
# Plain text with no marks or kerning: every dx and dy is 0, whatever the run direction and whitespace.
cases=("1|مرحبا " "1| مرحبا" "0|abc " "0| abc")
for c in "${cases[@]}"; do
  rtl=${c%%|*} text=${c#*|}
  bad=$(out/demo/lawh-bidi-caret --shape 20 "$rtl" "$text" | awk 'NR > 1 && ($4 != "0.0000" || $5 != "0.0000")' | head -1)
  if [[ -n "$bad" ]]; then echo "host-check: \`$text\` rtl=$rtl: glyph off its pen: $bad" >&2; fail=1; fi
done
# A mark carries its offset: the fatha over meem is raised (dy > 0).
dy=$(out/demo/lawh-bidi-caret --shape 20 1 "مَ" | awk 'NR > 1 && $5 + 0 > 0 { n++ } END { print n + 0 }')
[[ "$dy" -ge 1 ]] || { echo "host-check: the fatha in مَ has no y offset" >&2; fail=1; }
[[ $fail == 0 ]] && echo "host-check: shaping replies pass"
exit $fail
