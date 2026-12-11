#!/bin/bash
# what: spec 008 R10 skeleton. Runs scripts/check-torture.sh, then the row tests (`bayan test --json`, tests whose
#       name starts `B0NN `), and writes out/torture/report.txt: one line per taxonomy row (pass, fail or gap with
#       its owner step) and the three counts. The HTML half and the reference run are T12-T13.
#       --fuzz <seconds> adds the long fuzz run (spec 008 R8, tools/torture/fuzz.byn): it prints the seed and the
#       case count; on a finding it prints the reproducer, and on a panic the case it was on (tmp/torture/fuzz-case.txt).
#       --perf adds the layout time check (R9, tools/torture/perf.byn) against testdata/torture/budgets.txt;
#       --perf-record measures and rewrites that file (budget = measured x 3) with this machine and commit.
#       Both tools are staged beside a link to src/kit under tmp/torture-tool/, as scripts/gen-goldens.sh does.
#       Writes only under out/ and tmp/ (and budgets.txt with --perf-record). Exit 1 when a row fails, the row map
#       is not clean, the fuzz run has a finding or a layout runs past its budget.
# use:  bash scripts/torture.sh [--fuzz <seconds> [--seed <n>]] [--perf | --perf-record]
set -euo pipefail
fuzz=""
seed=""
perf=""
while [ $# -gt 0 ]; do
  case $1 in
    --fuzz) fuzz=${2:?--fuzz needs a number of seconds}; shift 2 ;;
    --seed) seed=${2:?--seed needs a number}; shift 2 ;;
    --perf) perf=check; shift ;;
    --perf-record) perf=record; shift ;;
    *) echo "use: bash scripts/torture.sh [--fuzz <seconds> [--seed <n>]] [--perf | --perf-record]" >&2; exit 2 ;;
  esac
done
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] || { echo "torture: no bayan; set BAYAN" >&2; exit 1; }
bash scripts/check-torture.sh

mkdir -p tmp/torture out/torture
"$bayan" test --json --only B0 --only B1 --only B2 > tmp/torture/tests.json 2> tmp/torture/tests.err || true
# `"name": "B054 …"` is followed by `"status": "pass"` in the JSON; one `B0NN pass|fail` per row test.
awk -F'"' '
  /^ *"name": "B[0-9][0-9][0-9][ :]/ { id = substr($4, 1, 4) }
  /^ *"status": / && id != "" { print id, ($4 == "pass" ? "pass" : "fail"); id = "" }
' tmp/torture/tests.json | sort > tmp/torture/results.txt

rows=$(grep -o '^| B[0-9]\{3\} ' docs/architecture/006-text-failure-taxonomy.md | tr -d '| ' | sort)
{
  for id in $rows; do
    r=$(grep "^$id " tmp/torture/results.txt | cut -d' ' -f2 || true)
    if [ -n "$r" ]; then
      echo "$id $r"
    else
      g=$(grep "^$id " testdata/torture/gaps.txt | head -1)
      if [ -n "$g" ]; then
        echo "$id gap $(echo "$g" | awk -F' [|] ' '{print $3 " " $2}')"
      else
        echo "$id fail no test result (the test did not run)"
      fi
    fi
  done
} > tmp/torture/rows.txt
passed=$(grep -c '^B[0-9]* pass' tmp/torture/rows.txt || true)
gap=$(grep -c '^B[0-9]* gap' tmp/torture/rows.txt || true)
failed=$(grep -c '^B[0-9]* fail' tmp/torture/rows.txt || true)
{
  echo "Lawh text torture report (spec 008)"
  echo "rows: $(echo "$rows" | wc -l | tr -d ' ')  passed: $passed  gap: $gap  failed: $failed"
  echo
  cat tmp/torture/rows.txt
} > out/torture/report.txt
head -2 out/torture/report.txt | tail -1
status=0
[ "$failed" -eq 0 ] || status=1

if [ -n "$fuzz$perf" ]; then
  stage=tmp/torture-tool
  mkdir -p "$stage/fuzz" "$stage/perf"
  ln -sfn "$root/src/kit" "$stage/fuzz/kit"
  ln -sfn "$root/src/kit" "$stage/perf/kit"
  cp tools/torture/fuzz.byn "$stage/fuzz/fuzz.byn"
  cp tools/torture/perf.byn "$stage/perf/perf.byn"
fi
if [ -n "$fuzz" ]; then
  rm -f tmp/torture/fuzz-case.txt
  # The load average every 5 s, for a timing finding to report (fuzz.byn reads tmp/torture/loadavg.txt).
  ( while true; do printf '%s' "$(sysctl -n vm.loadavg 2>/dev/null || cat /proc/loadavg 2>/dev/null)" > tmp/torture/loadavg.txt
      sleep 5; done ) &
  loadpid=$!
  "$bayan" run "$stage/fuzz/fuzz.byn" -- "$fuzz" "$seed" > tmp/torture/fuzz.out 2> tmp/torture/fuzz.err && r=0 || r=$?
  kill "$loadpid" 2>/dev/null || true
  grep '^fuzz: ' tmp/torture/fuzz.out || true
  if [ "$r" -ne 0 ]; then
    status=1
    if ! grep -q '^fuzz: finding' tmp/torture/fuzz.out; then
      echo "fuzz: the run stopped (exit $r); last lines of tmp/torture/fuzz.err:"
      tail -5 tmp/torture/fuzz.err
      [ -f tmp/torture/fuzz-case.txt ] && { echo "fuzz: reproducer (the case it was on):"; cat tmp/torture/fuzz-case.txt; }
    fi
  fi
fi
if [ -n "$perf" ]; then
  budgets=testdata/torture/budgets.txt
  machine="$(uname -sm), $(sysctl -n machdep.cpu.brand_string 2>/dev/null || uname -p)"
  commit=$(git rev-parse --short HEAD 2>/dev/null || echo unknown)
  "$bayan" run "$stage/perf/perf.byn" -- "$perf" "$budgets" "$machine" "$commit" > tmp/torture/perf.out \
    2> tmp/torture/perf.err && r=0 || r=$?
  grep '^perf: ' tmp/torture/perf.out || tail -5 tmp/torture/perf.err
  [ "$r" -eq 0 ] || status=1
fi
exit "$status"
