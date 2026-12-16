#!/bin/bash
# what: spec 013 R2 negative test: a UI test with a handler over budget fails. Stages under tmp/budget-fail/ beside a
#       link to src/kit a program whose app loop, on a click of a button, loops 500 ms of wall time in the handler span
#       named "save button", then reads the calls with `UiTest.frames` (it must exit non-zero and its output hold
#       `budget save button `), and a control program with no loop (it must exit 0 and print no `budget` line).
#       Writes only under tmp/. Exit 0 when both do; 1 otherwise.
# use:  bash scripts/check-budget-fail.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "check-budget-fail: no bayan; set BAYAN" >&2; exit 1; }
stage=tmp/budget-fail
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
    let start = run.HandlerBudget.cpuNow()
    while run.HandlerBudget.cpuNow() - start < ms * 1000000 {
    }
}

void main() uses alloc, console, suspend {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    let save = ui.button(Text.verbatim("Save"), to: ui.root)
    var p = UiTest.fake("click:20x20", at: 200.0, by: 100.0)
    var loop = run.UiLoop.make()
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

# stage <name> <ms>: tmp/budget-fail/<name>/ holds main.byn, a link to src/kit and package.byn.
stage_program() {
  mkdir -p "$stage/$1"
  ln -sfn ../../../src/kit "$stage/$1/kit"
  cp package.byn "$stage/$1/package.byn"
  printf '%s' "${template//@MS@/$2}" >"$stage/$1/main.byn"
}

failed=0
for name in control fail; do
  ms=0
  [ "$name" = fail ] && ms=500
  stage_program "$name" "$ms"
  if ! "$bayan" build "$stage/$name/main.byn" -o "$stage/$name.bin" >"$stage/$name.log" 2>&1; then
    echo "check-budget-fail: the $name program does not build:" >&2
    grep -v "^warning" "$stage/$name.log" | head -20 >&2
    failed=1
    continue
  fi
  status=0
  "$stage/$name.bin" >"$stage/$name.out" 2>&1 || status=$?
  if [ "$name" = control ]; then
    if [ "$status" -eq 0 ] && grep -q "^pressed$" "$stage/$name.out" && ! grep -q "budget " "$stage/$name.out"; then
      echo "check-budget-fail: control passes (exit 0, no budget line)"
    else
      echo "check-budget-fail: control exit $status:" >&2
      head -20 "$stage/$name.out" >&2
      failed=1
    fi
  elif [ "$status" -ne 0 ] && grep -q "budget save button " "$stage/$name.out"; then
    echo "check-budget-fail: over budget fails (exit $status): $(grep -m1 "budget save button " "$stage/$name.out")"
  else
    echo "check-budget-fail: over budget exit $status without a failure naming \`budget save button \`:" >&2
    head -20 "$stage/$name.out" >&2
    failed=1
  fi
done
exit "$failed"
