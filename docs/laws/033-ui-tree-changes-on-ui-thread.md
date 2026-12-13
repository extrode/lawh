---
id: L033
title: Every UI tree change happens on the UI thread
status: enacted
enacted: 2026-12-13
kind: invariant
scope: src/kit/ui/
proof: tests/laws-responsive.test.byn
check: bash scripts/check-law.sh L033 && bash scripts/check-ui-send.sh
---

## Statement
For every change to the UI tree or to a control's state, the change happens on the UI thread. A change attempted from
any other thread is rejected, at build time where Bayān can tell and at run time otherwise, and leaves the tree as it
was (spec 013 L-c; R5).

## Counterexample looks like
A background task sets a label's text directly and the next frame shows the new text, or the change is applied with
no rejection reported.

## Proof notes
Proof: 4 tests in tests/laws-responsive.test.byn, each moving a `Table` to a worker thread (`Io.Evented(workers: 2)`) and back: append, remove, setName (tree) and setFlag (control state) are rejected with `offThread`, and the node count, children, name and state word are as before. The build-time rule (`ref Ui` sent to a compute worker fails with BYN6024) cannot run from a Bayān test; `scripts/check-ui-send.sh` proves it and `check:` runs it after the tests.
Mutation: `Table.onOwner` made `true || owner == threadSelf()` in src/kit/ui/node/node.byn (every mutation entry point checks it, so one place); all 4 tests failed with `assert a.off == 1`. Restored from a .bak.
