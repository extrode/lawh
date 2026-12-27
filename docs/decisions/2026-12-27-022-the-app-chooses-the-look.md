# 022 — The app chooses the look; Lawh offers the choices

Date: 2026-12-27. Status: accepted (owner).

## Decision

Where the OS look and an app's own look differ, the app maker picks. Lawh ships both: the OS default (for example the
native toolbar) and the means to customize it, as Dalil and Midad do. Whatever that customization needs from the kit is
Lawh's work, not the app's.

This settles the toolbar question of spec 024. Control sizes follow the same rule: OS sizes by default, app-settable.

## Consequences

- A new look feature is not done until an app can keep the default, restyle it or replace it.
- Workarounds Midad and Dalil wrote for things Lawh should do are candidates to move into Lawh
  (`docs/research/adoptable-controls-2026-12-27.md`).
