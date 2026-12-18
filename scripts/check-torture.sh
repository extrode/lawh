#!/bin/bash
# what: spec 008 R1. Every row id of the failure taxonomy has exactly one test (a `test "B0NN ..."` in
#       tests/torture-b*.test.byn) or exactly one line in testdata/torture/gaps.txt, never both and never neither; a
#       test naming an id the taxonomy lacks fails; a gap line must read `B0NN | <missing feature> | T<2..13>`.
#       Spec 008 R2: each count constant in tests/text-conformance-counts.test.byn equals the data lines of its file under
#       testdata/unicode/18.0.0/. Each failure names the row or constant. Reads files only; writes nothing. Exit 0 when clean.
# use:  bash scripts/check-torture.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
taxonomy=docs/architecture/006-text-failure-taxonomy.md
gaps=testdata/torture/gaps.txt
[ -f "$taxonomy" ] || { echo "check-torture: no $taxonomy" >&2; exit 1; }
[ -f "$gaps" ] || { echo "check-torture: no $gaps" >&2; exit 1; }

rows=$(grep -o '^| B[0-9]\{3\} ' "$taxonomy" | tr -d '| ' | sort)
[ -n "$rows" ] || { echo "check-torture: no rows in $taxonomy" >&2; exit 1; }
tests=$(cat tests/torture-b*.test.byn | grep -o '^test "B[0-9]\{3\}[ :]' | sed 's/^test "//; s/[ :]$//' | sort)
ids=$(grep -v '^#' "$gaps" | grep -v '^[[:space:]]*$' | grep -o '^B[0-9]\{3\} ' | tr -d ' ' | sort || true)

failed=0
fail() { echo "check-torture: $1" >&2; failed=1; }

# A gap line is `B0NN | feature | T2..T13`, and nothing else.
while IFS= read -r line; do
  case $line in '#'*|'') continue ;; esac
  echo "$line" | grep -Eq '^B[0-9]{3} \| [^|]*[^| ] \| T([2-9]|1[0-3])$' \
    || fail "malformed gap line (want 'B0NN | feature | T2..T13'): $line"
done < "$gaps"

named=$(printf '%s\n%s\n' "$tests" "$ids" | grep . | sort -u || true)
for id in $named; do
  grep -qx "$id" <<< "$rows" || fail "$id is named by a test or gap line but is not a taxonomy row"
done

for id in $rows; do
  t=$(echo "$tests" | grep -cx "$id" || true)
  g=$(echo "$ids" | grep -cx "$id" || true)
  if [ "$t" -gt 1 ]; then fail "$id has $t tests"; fi
  if [ "$g" -gt 1 ]; then fail "$id has $g gap lines"; fi
  if [ "$t" -ge 1 ] && [ "$g" -ge 1 ]; then fail "$id has both a test and a gap line"; fi
  if [ "$t" -eq 0 ] && [ "$g" -eq 0 ]; then fail "$id has neither a test nor a gap line"; fi
done

# R2: each conformance count constant in tests/text-conformance-counts.test.byn equals the data lines of its file.
ucd=testdata/unicode/18.0.0
counts=tests/text-conformance-counts.test.byn
datalines() { grep -v '^[[:space:]]*#' "$1" | grep -v '^[[:space:]]*$' | grep -v '^@' || true; }
expect_count() {
  local name=$1 want=$2 have
  have=$(sed -n "s/^const i64 $name = \([0-9]*\)\$/\1/p" "$counts")
  [ "$have" = "$want" ] || fail "$counts: $name is '$have', $(echo "$want") data lines in the file"
}
[ -f "$counts" ] || fail "no $counts"
if [ -f "$counts" ]; then
  expect_count conformanceGraphemeCases "$(datalines $ucd/auxiliary/GraphemeBreakTest.txt | wc -l | tr -d ' ')"
  expect_count conformanceWordCases "$(datalines $ucd/auxiliary/WordBreakTest.txt | wc -l | tr -d ' ')"
  expect_count conformanceLineBreakCases "$(datalines $ucd/auxiliary/LineBreakTest.txt | wc -l | tr -d ' ')"
  expect_count conformanceBidiCharacterCases "$(datalines $ucd/BidiCharacterTest.txt | wc -l | tr -d ' ')"
  expect_count conformanceBidiTestLines "$(datalines $ucd/BidiTest.txt | wc -l | tr -d ' ')"
  expect_count conformanceBidiTestCases "$(datalines $ucd/BidiTest.txt | awk -F';' '{b=$2+0; n+=(b%2)+int(b/2)%2+int(b/4)%2} END {print n+0}')"
fi

if [ "$failed" -ne 0 ]; then exit 1; fi
echo "check-torture: $(echo "$rows" | wc -l | tr -d ' ') rows: $(echo "$tests" | grep -c . || true) tested, $(echo "$ids" | grep -c . || true) known gaps"
