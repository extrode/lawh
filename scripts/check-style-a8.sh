#!/bin/bash
# what: spec 005 A8, one table entry adds a property. Copies src (the package needs src/lawh too) and tools/style into tmp/style-a8/, appends the one
#       entry of tests/fixtures/style-a8/table-entry.txt to the copied property table (after the last `all()` row, nothing
#       else edited), regenerates properties-gen.byn there, compiles tests/fixtures/style-a8/app.css, and runs the fixture
#       test there with `bayan test`. The real table and tests are untouched. Exit 0 when the property compiles and
#       cascades. SKIP_GEN=1 skips the regeneration (a break-check: the run must fail).
# use:  bash scripts/check-style-a8.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] && [ -x "$bayan" ] || { echo "no bayan at \"$bayan\": install Bayān 0.5.3 or set BAYAN"; exit 1; }

work=tmp/style-a8
fixture=tests/fixtures/style-a8
rm -rf "$work"
mkdir -p "$work/src" "$work/tools" "$work/tests" "$work/tool"
cp -R src/. "$work/src/"
cp -R tools/style "$work/tools/style"
cp package.byn "$work/package.byn"
cp package.byn "$work/tool/package.byn"
ln -sfn "$root/$work/src/kit" "$work/tool/kit"
cp "$work/tools/style/gen-properties.byn" "$work/tool/gen-properties.byn"
cp "$work/tools/style/compile.byn" "$work/tool/compile.byn"

table="$work/src/kit/css/properties.byn"
last=$(grep -n 'rows.append(Prop {' "$table" | tail -1 | cut -d: -f1)
{ head -n "$last" "$table"; cat "$fixture/table-entry.txt"; tail -n +"$((last + 1))" "$table"; } >"$table.new"
mv "$table.new" "$table"
cmp -s "$table" src/kit/css/properties.byn && { echo "the table entry was not inserted"; exit 1; }

log="$work/run.log"
if [ "${SKIP_GEN:-}" != 1 ]; then
  "$bayan" run "$work/tool/gen-properties.byn" -- "$work/src/kit/ui/style/properties-gen.byn" >"$log" 2>&1 || { cat "$log"; exit 1; }
fi
"$bayan" run "$work/tool/compile.byn" -- "$fixture/app.css" "$work/tests/a8-sheet.test.byn" a8-sheet >"$log" 2>&1 || { cat "$log"; exit 1; }
cp "$fixture/a8.test.byn.in" "$work/tests/a8.test.byn"
(cd "$work" && "$bayan" test --only "A8:") >"$log" 2>&1 || { tail -30 "$log"; echo "A8 failed"; exit 1; }
grep -q "1 passed" "$log" || { tail -30 "$log"; echo "A8: the fixture test did not run"; exit 1; }
echo "A8: a one-entry property compiles, cascades and is named by the generated tables"
