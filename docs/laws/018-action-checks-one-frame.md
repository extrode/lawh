---
id: L018
title: A driver action posts input only after its checks hold on one frame
status: enacted
enacted: 2026-12-11
kind: invariant
scope: src/kit/driver/
proof: tests/driver-laws.test.byn
check: bash scripts/check-law.sh L018
---

## Statement
For every driver action and every sequence of `idle` reports from the app, the action's input events are posted
only after every check in its check set (docs/specs/007-ui-driver/007-plan.md, actionability table; with `force`,
attached and visible) has held for the resolved element on the same `idle` frame, and that frame is the latest one
the driver has read when it posts.

## Counterexample looks like
A button is disabled at frame 4 and moving between frames 4 and 5. The driver checks "enabled" at frame 5 and
"stable" against frames 3 and 4, then clicks. No single frame had both checks hold.

## Proof notes
400 seeded frame sequences over a fake host. Mutation: `ready` compared `stable` against the frame two idles back while other checks read the newest; the test failed with `L018 counterexample: seed 15, press force false: stable did not hold on frame 3; frames …`. Known blind spot: removing the pointer re-read before posting is not caught, since the fake host changes frames only on an `idle` read.
