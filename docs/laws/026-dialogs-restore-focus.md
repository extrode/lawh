---
id: L026
title: Closing dialogs restores focus
status: proposed
kind: invariant
scope: src/kit/ui/control/
---

## Statement
After any sequence of dialog opens and closes, when the last open dialog closes, focus is on the control that was
focused before the first of them opened, if that control is still present; otherwise on the first focusable control
of the window. While a dialog is open, Tab and shift-Tab never move focus outside it (spec 011 LC4; R10).

## Counterexample looks like
A field has focus, dialog A opens, dialog B opens over it, B closes, A closes: focus is on the window or on A's
last button instead of the field.
