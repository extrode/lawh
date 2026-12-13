---
id: L033
title: Every UI tree change happens on the UI thread
status: enacted
enacted: 2026-12-13
kind: invariant
scope: src/kit/ui/
---

## Statement
For every change to the UI tree or to a control's state, the change happens on the UI thread. A change attempted from
any other thread is rejected, at build time where Bayān can tell and at run time otherwise, and leaves the tree as it
was (spec 013 L-c; R5).

## Counterexample looks like
A background task sets a label's text directly and the next frame shows the new text, or the change is applied with
no rejection reported.
