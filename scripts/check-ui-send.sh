#!/bin/bash
# what: spec 013 R5 negative compile test. Stages a control program under tmp/ui-send/ beside a link to src/kit that
#       sends a copied number to a compute worker (it must build), and a copy that passes `ref Ui` to a compute worker
#       instead (it must fail to build with the `ref` argument diagnostic BYN6024).
#       Writes only under tmp/. Exit 0 when the control builds and the negative fails that way; 1 otherwise.
# use:  bash scripts/check-ui-send.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "check-ui-send: no bayan; set BAYAN" >&2; exit 1; }
stage=tmp/ui-send
rm -rf "$stage"
code="BYN6024"

# The program; @1@ is the parameter of the compute worker, @2@ the argument sent to it.
template='import kit
import kit.locale
import kit.platform
import kit.ui.control
import kit.ui.node
import kit.ui.render.contract
import kit.ui.style

i64 work(@1@) uses suspend {
    return 1
}

void main() uses alloc, console, suspend {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    var sent: i64 = 0
    scope(workers: .compute) {
        let job = spawn work(@2@)
        sent = job.join()
    }
    print($"sent {sent} {ui.root.slot}")
}
'

# stage_program <name> <parameter> <argument>: tmp/ui-send/<name>/ holds main.byn, a link to src/kit and package.byn,
# because every file beside an entry is one module, so each program needs its own directory.
stage_program() {
  local p=${template//@1@/$2}
  p=${p//@2@/$3}
  mkdir -p "$stage/$1"
  ln -sfn "$root/src/kit" "$stage/$1/kit"
  cp package.byn "$stage/$1/package.byn"
  printf '%s' "$p" >"$stage/$1/main.byn"
}

failed=0
stage_program control "i64 n" "i64(ui.root.slot)"
if "$bayan" build "$stage/control/main.byn" -o "$stage/control.bin" >"$stage/control.log" 2>&1; then
  echo "check-ui-send: control builds"
else
  echo "check-ui-send: the control program does not build:" >&2
  grep -v "^warning" "$stage/control.log" | head -20 >&2
  failed=1
fi
stage_program ref-ui "ref Ui u" "ref ui"
if "$bayan" build "$stage/ref-ui/main.byn" -o "$stage/ref-ui.bin" >"$stage/ref-ui.log" 2>&1; then
  echo "check-ui-send: a compute worker accepted ref Ui" >&2
  failed=1
elif ! grep -q "error $code" "$stage/ref-ui.log"; then
  echo "check-ui-send: ref Ui failed without $code:" >&2
  grep -v "^warning" "$stage/ref-ui.log" | head -20 >&2
  failed=1
else
  echo "check-ui-send: a compute worker rejects ref Ui ($code)"
fi
exit "$failed"
