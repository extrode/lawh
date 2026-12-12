#!/bin/bash
# what: spec 012 R1 negative compile test. Stages a control program under tmp/text-params/ beside a link to src/kit that
#       calls label, button, checkbox, setText, statusBar and setStatus with `Text` (it must build), then six copies
#       with one `Text` argument replaced by "plain" (each must fail to build with the type-mismatch diagnostic BYN2202).
#       Writes only under tmp/. Exit 0 when the control builds and all six fail that way; 1 otherwise.
# use:  bash scripts/check-text-params.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "check-text-params: no bayan; set BAYAN" >&2; exit 1; }
stage=tmp/text-params
rm -rf "$stage"
code="BYN2202"

# The control program; each @N@ marks a `Text` argument a negative program replaces.
template='import kit
import kit.locale
import kit.platform
import kit.ui.control
import kit.ui.node
import kit.ui.render.contract
import kit.ui.style

void main() uses alloc, console {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    let l = ui.label(@1@, to: ui.root)
    let b = ui.button(@2@, to: ui.root)
    let c = ui.checkbox(@3@, to: ui.root)
    ui.setText(l, to: @4@)
    let bar = control.statusBar(ref ui, to: ui.root, as: @5@)
    control.setStatus(ref ui, for: bar, to: @6@)
    print($"built {b.slot} {c.slot}")
}
'
good=(
  'Text.verbatim("one")' 'Msg.dialogCancel()' 'Text.verbatim("three")'
  'Msg.dialogCancel()' 'Text.verbatim("five")' 'Msg.dialogOk()'
)
names=(label button checkbox setText statusBar setStatus)

# program <index of the argument to make "plain", or 0 for none>
program() {
  local p=$template i
  for i in 1 2 3 4 5 6; do
    if [ "$i" = "$1" ]; then p=${p//@$i@/\"plain\"}; else p=${p//@$i@/${good[$((i - 1))]}}; fi
  done
  printf '%s' "$p"
}

# stage <name> <index>: tmp/text-params/<name>/ holds main.byn, a link to src/kit and package.byn, because every file
# beside an entry is one module, so each program needs its own directory.
stage_program() {
  mkdir -p "$stage/$1"
  ln -sfn "$root/src/kit" "$stage/$1/kit"
  cp package.byn "$stage/$1/package.byn"
  program "$2" >"$stage/$1/main.byn"
}

failed=0
stage_program control 0
if "$bayan" build "$stage/control/main.byn" -o "$stage/control.bin" >"$stage/control.log" 2>&1; then
  echo "check-text-params: control builds"
else
  echo "check-text-params: the control program does not build:" >&2
  grep -v "^warning" "$stage/control.log" | head -20 >&2
  failed=1
fi
for i in 1 2 3 4 5 6; do
  n=${names[$((i - 1))]}
  stage_program "plain-$n" "$i"
  if "$bayan" build "$stage/plain-$n/main.byn" -o "$stage/plain-$n.bin" >"$stage/plain-$n.log" 2>&1; then
    echo "check-text-params: $n accepted a plain string" >&2
    failed=1
  elif ! grep -q "error $code" "$stage/plain-$n.log"; then
    echo "check-text-params: $n failed without $code:" >&2
    grep -v "^warning" "$stage/plain-$n.log" | head -20 >&2
    failed=1
  else
    echo "check-text-params: $n rejects a plain string ($code)"
  fi
done
exit "$failed"
