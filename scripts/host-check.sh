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
  reply=$(out/demo/lawh-bidi-caret --shape 20 "$rtl" "$text") \
    || { echo "host-check: \`$text\` rtl=$rtl: the host failed" >&2; fail=1; continue; }
  glyphs=$(awk 'NR > 1' <<<"$reply" | wc -l | tr -d ' ')
  [[ "$glyphs" -ge 4 ]] || { echo "host-check: \`$text\` rtl=$rtl: $glyphs glyphs" >&2; fail=1; }
  bad=$(awk 'NR > 1 && ($4 + 0 != 0 || $5 + 0 != 0)' <<<"$reply" | head -1)
  if [[ -n "$bad" ]]; then echo "host-check: \`$text\` rtl=$rtl: glyph off its pen: $bad" >&2; fail=1; fi
done
# A mark carries its offset: the fatha over meem is raised (dy > 0).
dy=$(out/demo/lawh-bidi-caret --shape 20 1 "مَ" || echo) && dy=$(awk 'NR > 1 && $5 + 0 > 0 { n++ } END { print n + 0 }' <<<"$dy")
[[ "$dy" -ge 1 ]] || { echo "host-check: the fatha in مَ has no y offset" >&2; fail=1; }

# The snapshot comes when the program asks for an event with none left, even if it presented once for three keys.
# Run in the background and killed after 20 s: the bug this guards against is a hang.
mkdir -p tmp/host-check
shot="$root/tmp/host-check/lazy.png"
rm -f "$shot"
out/demo/lawh-bidi-caret --program "$root/testdata/host/lazy-program.sh" --snapshot "$shot" \
  --keys right,shift-left,row-left,shift-row-right,text:61 >/dev/null 2>&1 &
pid=$!
for _ in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
if kill -0 "$pid" 2>/dev/null; then kill "$pid"; echo "host-check: snapshot of a program that skips frames hung" >&2; fail=1
elif ! wait "$pid" || [[ ! -s "$shot" ]]; then echo "host-check: snapshot of a program that skips frames failed" >&2; fail=1; fi

# --keys: ASCII hex of valid UTF-8 only; each bad entry is a usage error (exit 2) before the program starts.
for k in jump text:6 text:ff text:c3 text:００; do
  set +e; out/demo/lawh-bidi-caret --program /usr/bin/true --snapshot "$shot" --keys "$k" >/dev/null 2>&1; code=$?; set -e
  [[ $code == 2 ]] || { echo "host-check: --keys $k exited $code, expected 2" >&2; fail=1; }
done

[[ $fail == 0 ]] && echo "host-check: shaping, snapshot and key checks pass"
exit $fail
