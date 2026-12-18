---
id: L023
title: Restyling a control never changes its behaviour
status: proposed
kind: property
scope: src/kit/ui/control/
---

## Statement
For every built-in control and every replacement of its look (any style sheet, including one that restyles or hides
its parts), the same sequence of key, text and pointer events at the control's own parts gives the same posted
control events, the same focus order and focus changes, and the same accessibility role, name and capabilities as
under the default look (spec 011 LC1; R1, R3).

## Counterexample looks like
A sheet that sets the checkbox's `box` part to `display: none` makes Space no longer post `change`, or makes the
checkbox drop out of the Tab order, or makes its AX element lose the toggle capability.
