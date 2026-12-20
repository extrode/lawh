---
id: L047
title: IME commits reach the source once
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn
---

## Statement
For every sequence of marked, unmark, insert, cancel and focus events, the source receives exactly the committed
strings, each once, at the carets; marked text never reaches it; `insertText:` followed at once by `unmarkText`
commits once (spec 018 R15, R16).

## Counterexample looks like
A Kotoeri commit arrives twice (once from `insertText:`, once from the `unmarkText` after it), or a composition
the user cancelled is sent to the source as an edit.
