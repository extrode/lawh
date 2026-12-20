# 011 — Native look and controls by default on each OS (2026-12-19)

**Decision (owner):** on each OS, Lawh apps look and behave native by default: the native theme and native-looking,
native-behaving controls. "Users shouldn't be able to tell this app is different or anything other than native,
unless a custom theme was applied." Each OS has its own theme (macOS, Windows, Linux/GTK). A set of unified Lawh
themes may come later, as options.

Supersedes spec 011's design language §7.2 (2026-12-12: one Lawh theme tuned per OS, native-like sheets optional).
The Lawh theme stays as the first unified theme an app can pick.

What follows:
- The bar is indistinguishable, measured: spec 016's native parity (AppKit and SwiftUI twins, look, behaviour, AX)
  becomes the acceptance test for each OS theme, not a report.
- How to get there is an open design question for a spec: draw the native look ourselves (needs `box-shadow`,
  gradients, vibrancy, the OS's metrics and animations, per-OS goldens) or host real native controls where drawing
  falls short (option C, rejected on 2026-12-12, reopened by this decision). Likely a mix; the spec decides per control.
- Scheduled for 0.3.0 with the remaining controls (owner, 2026-12-19); macOS first. 0.2.0 takes Dalil's grid
  blockers instead.
- Behaviour (keys, chords, menus, panels) already follows each OS (spec 006) and stays.
