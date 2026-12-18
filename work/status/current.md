# Current

What's in flight right now. Keep it SMALL: one focus at a time where possible.

Exactly **one** task, the one being worked on right now. Not a list: the list is `../tasklist.md`,
and this is a window onto one entry of it. If two things are genuinely in flight, that is a fact
worth seeing here rather than hiding, but it is the exception.

- Release 0.1.0 (plan `docs/plans/2026-12-18-010-release-0-1-0.md`), branch `work/1218-release`: bugs fixed, headless
  gates running; native gates wait for an unlocked screen; then dev → main `--no-ff`, tag `v0.1.0` locally. After it:
  014 T7–T11 (0.2.0).

Log (one line every 2 hours, newest last):
- 2026-12-17 night: T6 merged; side fixes merged: seed 111 BOM (CFString), close-request on driven windows, one focused AX node in a list, kit.io save on Linux (Linux run not done: no bayan on ghosthive).
- 2026-12-18: release prep. Fixed: driven-window ticking (797 s → 1 s), off-screen wakes, driven resize race, driver-accept (cause: locked screen; script now refuses it). Linux suite green (scripts/linux-check.sh). build-check parallel (824 → 246 s).
