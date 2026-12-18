#!/bin/bash
# what: spec 013 R10 negative test: a UI test with a turn past the hang threshold fails. Stages under tmp/hang-fail/
#       beside a link to src/kit a program whose app loop has `hangMs = 100` and, on a click of a button, loops 300 ms
#       of wall time in the handler, then reads the calls with `UiTest.frames` (it must exit non-zero and its output
#       hold `hang save button `), and a control program with a 0 ms handler (it must exit 0 and print no `hang` line).
#       The handler budget is set high so only the hang report can fail it. Writes only under tmp/. Exit 0 when both
#       do; 1 otherwise.
# use:  bash scripts/check-hang-fail.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "check-hang-fail: no bayan; set BAYAN" >&2; exit 1; }
stage=tmp/hang-fail
rm -rf "$stage"

# The program; @MS@ is how long the click handler loops.
template='import kit
import kit.locale
import kit.platform
import kit.ui.access
import kit.ui.control
import kit.ui.node
import kit.ui.render.contract
import kit.ui.run
import kit.ui.style
import kit.ui.testkit

void spin(i64 ms) {
    let start = run.HandlerBudget.now()
    while run.HandlerBudget.now() - start < ms * 1000000 {
    }
}

void main() uses alloc, console, suspend {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    let save = ui.button(Text.verbatim("Save"), to: ui.root)
    var p = UiTest.fake("click:20x20", at: 200.0, by: 100.0)
    var loop = run.UiLoop.make()
    loop.hangMs = 100
    loop.budget.limitMs = 100000
    while true {
        loop.endTurn()
        let e = loop.next(ref p, busy: false)
        break if e.kind == .quit
        let _ = ui.handle(e, to: ref p)
        if e.kind == .control && e.key == "press" && e.source == Access.key(save) {
            loop.name("save button")
            spin(@MS@)
            print("pressed")
        }
        loop.frame()
        ui.frame(to: ref p)
    }
    loop.flush(ref p)
    let frames = UiTest.frames(p.calls.span)
    print($"frames {frames.length}")
}
'

# stage <name> <ms>: tmp/hang-fail/<name>/ holds main.byn, a link to src/kit and package.byn.
stage_program() {
  mkdir -p "$stage/$1"
  ln -sfn ../../../src/kit "$stage/$1/kit"
  cp package.byn "$stage/$1/package.byn"
  printf '%s' "${template//@MS@/$2}" >"$stage/$1/main.byn"
}

failed=0
for name in control fail; do
  ms=0
  [ "$name" = fail ] && ms=300
  stage_program "$name" "$ms"
  if ! "$bayan" build "$stage/$name/main.byn" -o "$stage/$name.bin" >"$stage/$name.log" 2>&1; then
    echo "check-hang-fail: the $name program does not build:" >&2
    grep -v "^warning" "$stage/$name.log" | head -20 >&2
    failed=1
    continue
  fi
  status=0
  "$stage/$name.bin" >"$stage/$name.out" 2>&1 || status=$?
  if [ "$name" = control ]; then
    if [ "$status" -eq 0 ] && grep -q "^pressed$" "$stage/$name.out" && ! grep -q "hang " "$stage/$name.out"; then
      echo "check-hang-fail: control passes (exit 0, no hang line)"
    else
      echo "check-hang-fail: control exit $status:" >&2
      head -20 "$stage/$name.out" >&2
      failed=1
    fi
  elif [ "$status" -ne 0 ] && grep -q "hang save button " "$stage/$name.out"; then
    echo "check-hang-fail: over the hang limit fails (exit $status): $(grep -m1 "hang save button " "$stage/$name.out")"
  else
    echo "check-hang-fail: over the hang limit exit $status without a failure naming \`hang save button \`:" >&2
    head -20 "$stage/$name.out" >&2
    failed=1
  fi
done
exit "$failed"
