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

# The program; pass "fail" as argv[1] to spin 500 ms in the click handler, or "control" for 0 ms.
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

void main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    var i64 ms = 0
    ms = 500 if args.length > 0 && args[0] == "fail"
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
            spin(ms)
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

mkdir -p "$stage/prog"
ln -sfn ../../../src/kit "$stage/prog/kit"
cp package.byn "$stage/prog/package.byn"
printf '%s' "$template" >"$stage/prog/main.byn"

if ! "$bayan" build "$stage/prog/main.byn" -o "$stage/prog.bin" >"$stage/prog.log" 2>&1; then
  echo "check-budget-fail: the program does not build:" >&2
  grep -v "^warning" "$stage/prog.log" | head -20 >&2
  exit 1
fi

failed=0
for name in control fail; do
  status=0
  "$stage/prog.bin" "$name" >"$stage/$name.out" 2>&1 || status=$?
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
