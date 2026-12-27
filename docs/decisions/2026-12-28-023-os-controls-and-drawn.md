# 023 — OS controls and drawn controls, the developer chooses (2026-12-28)

**Decision (owner):** Lawh offers both the OS's real controls and its own drawn ones through one API. The developer
picks the OS default or a Lawh-made control, and may mix them in one app. The drawn macOS work is kept: perfected,
it becomes a theme.

Refines decisions 011 and 022. Not yet proven: the real-controls spike must show that mixing works (overlays, focus,
scrolling, right-to-left text) before a spec.
