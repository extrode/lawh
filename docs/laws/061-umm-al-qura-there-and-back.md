---
id: L061
title: The Umm al-Qura calendar goes there and back
status: proposed
kind: property
scope: src/kit/locale/
proof: tests/locale-calendar.test.byn
check: bash scripts/check-law.sh L061
---

## Statement
For every day the Umm al-Qura table covers, going to it and back gives the day, and the next day is the next (spec 020,
law LD).

## Counterexample looks like
A month of 29 days taken for 30: its last day goes to the first of the next month and comes back a day later.

## Proof notes
Every one of the table's 106,665 days, not a sample.
