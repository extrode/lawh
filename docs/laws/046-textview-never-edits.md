---
id: L046
title: The view never edits
status: proposed
kind: invariant
scope: src/kit/ui/control/textview*.byn, src/kit/ui/control/string-source.byn
---

## Statement
The source's text changes only through `ITextViewSource.edit` calls the app applied; the text the view shows equals
the source's text at its revision plus marked text, ghost text and inlays (spec 018 R9, R12).

## Counterexample looks like
A refused edit (no `textChanged`) still changes the shown text, or the view draws a line from a cached copy that
differs from what `read` returns at the current revision.
