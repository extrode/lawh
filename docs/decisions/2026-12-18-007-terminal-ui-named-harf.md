# 007: Lawh's terminal UI is named Harf

Date: 2026-12-18. Status: accepted (owner). Work not started; after 0.2.0.

**Decision.** The terminal UI (TUI) built on Lawh is named **Harf** (حرف, "letter"): a terminal cell holds one letter,
and the name sits with Lawh (tablet), Midad (ink) and Bayān (clear speech).

**Shape.** A second Lawh host drawing to a cell grid, sharing Lawh's tree, CSS, layout, text (UAX #9 in
`src/kit/ui/text/bidi.byn`, widths in `width.byn`, graphemes) and test driver. Not a separate library.

**Gate before committing to it.** A one-day Arabic spike across Ghostty, kitty, iTerm2, VTE (GNOME Terminal), Konsole
and Terminal.app: mixed Arabic, Latin, digits and brackets; joining and lam-alef; harakat; resize while wrapped;
selection and copy. It records which terminals reorder themselves (implicit mode), which honor BDSM
(`CSI 8 h/l`, probed with `DECRQM`), and which shape Arabic across cells. Patching Ghostty (MIT) to support explicit
mode is an option if the spike shows it's the gap.

**Needs from Bayān.** `~/Developer/ikhbat.org/handoff/lawh-bayan-2026-12-18-harf/README.md`.

**Alternatives considered.** Satr (سطر, "line"), Raqm (رقم, "inscription").
