# Current

What's in flight right now. Keep it SMALL: one focus at a time where possible.

Exactly **one** task, the one being worked on right now. Not a list: the list is `../tasklist.md`,
and this is a window onto one entry of it. If two things are genuinely in flight, that is a fact
worth seeing here rather than hiding, but it is the exception.

- 0.3 (plan `docs/plans/2026-12-20-012-path-to-1-0.md`): 0.2.0 shipped 2026-12-21. Done: styled label runs
  (`ui.setSpans`) and app stylesheet call (`Ui.addSheet`). **In progress: group headers and icon view** (plan 014).
  Implemented: GridMode.icons, icon geometry, icon painting, group header rowKind support, rowKind rendering.
  Next: test compilation, verify features work, then multi-row edit and unified title bar.

Log (one line every 2 hours, newest last):
- 2026-12-17 night: T6 merged; side fixes merged: seed 111 BOM (CFString), close-request on driven windows, one focused AX node in a list, kit.io save on Linux (Linux run not done: no bayan on the Linux test host).
- 2026-12-18: release prep. Fixed: driven-window ticking (797 s → 1 s), off-screen wakes, driven resize race, driver-accept (cause: locked screen; script now refuses it). Linux suite green (scripts/linux-check.sh). build-check parallel (824 → 246 s).

- 2026-12-18 10:55: v0.1.0 released (main 5f7ef98, ISL-NC 1.2); 014 T7–T10 merged, T11 docs merged; frame leak worker running.
- 2026-12-18 14:50: dev 5d06247 pushed, release-check 19/19. Merged today: native leak fix + perf gate, live resize, 008 text torture, website, release scripts, public README, driver-check gate, long-line shaping, kit ar catalog. Branches cleaned (archive/* tags). Digest written.
- 2026-12-18 evening: live resize fast drags, idle CPU, AX parity, typing 4.69 → 1.38 ms/key; editor research round 2; session report written. Screen released to the owner.
