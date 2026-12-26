---
id: L060
title: What a field shows reads back as its value
status: proposed
kind: property
scope: src/kit/ui/control/
proof: tests/control-fuzz.test.byn
check: bash scripts/check-law.sh L060
---

## Statement
For every locale and every value a number, date or time field can hold, reading the text it shows gives the value (spec
020, law LC).

## Counterexample looks like
A German number field that shows "1.234,5" and reads it as 1.2345; a Saudi date field whose copied Umm al-Qura date
pastes as another day.

## Proof notes
Copy, another value, paste, in number, date and time fields of random values in 12 locales (Arabic, Persian and Hindi
digits, right to left, Umm al-Qura); 10,000 random numbers written and read in five locales, with and without group
marks. The locales are samples, not all of them.
