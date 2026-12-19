# 013 — App API shape: the owner's answers to D1–D10 of doc 023 (2026-12-19)

Doc: `docs/architecture/023-app-api-shape-review.md` (rev 5). Answers given by the owner, verbatim in substance.

- **D1 markup, gated.** Wait for the proof gate, but the criterion is fixed now and not reopened after the ports:
  on **both** ports (Dalil's batch rename, Midad's find bar), (1) L2 has **≥30% fewer lines** than L1 after
  `bayan format`, without blank lines and comments; (2) **both** bug classes, a stale handle into a dropped region and
  a binding that allocates, become compile errors; (3) **allocations are equal**. All three or L1 is the API.
- **D2** plain fields, synced per changed element. **Yes.**
- **D3** `for: .action`, no `on` prefix. **Yes.**
- **D4** fixed point at the API, 1/64 pt in an i32 (≈0.02 px at 150%). **Yes; settle before L1 ships**: units are the
  hardest thing to change in a public API.
- **D5** particles as §5. **Yes**, on the plan's condition: one rename, when both the 0.5.8 pin and Q1312 land, with
  a `bayan format` fix-it.
- **D6** tests query by role and name. **Yes.**
- **D7** native controls take layout only (clamped at runtime); visual properties on lookless controls. **Yes.**
- **D8** `context:` for translators. **Yes.**
- **D9** `mod+s`. **Yes, with `cmd-s` accepted as an alias for one release**: that is what makes it painless for
  existing code.
- **D10** key routing as §7.3 rev 5 (modifier tier to commands, AltGr exception, other keys control first then
  bubble, editing keys are commands on the focused control). **Yes.**

Also answered the same day:
- **Grid at 10M rows:** 1M rows must meet the 33 ms first frame; 10M may be slower. For now: more benchmarks later.
- **017 R13a:** a disabled app command still takes its chord from the grid. **Kept.**
- **Screen use:** checks that need the screen run moved off it (a window off the visible area, or a second
  desktop) while the owner is at the machine; otherwise ask first.
