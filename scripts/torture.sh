#!/bin/bash
# what: spec 008 R10 skeleton. Runs scripts/check-torture.sh, then the row tests (`bayan test --json`, tests whose
#       name starts `B0NN `), and writes out/torture/report.txt: one line per taxonomy row (pass, fail or gap with
#       its owner step) and the three counts. The HTML half and the long runs (fuzz, perf, reference) are T11-T13.
#       Writes only under out/ and tmp/. Exit 1 when a row fails or the row map is not clean.
# use:  bash scripts/torture.sh
set -euo pipefail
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
[ "$failed" -eq 0 ]
