# 003 — Each OS shapes and draws its own text; Bayān callbacks come before more OS work

Date: 2026-12-11. Decided by the owner, after the Neon C/FFI and architecture reviews
(`tmp/neon-review/ffi-review.out`, `arch-review.out`).

## Decision

1. **Shaping.** The constitution's "one shaper on every OS, the OS only rasterizes" is replaced: each OS back end
   shapes and draws glyphs with the OS's own text engine (CoreText on macOS; DirectWrite on Windows; on Linux the
   desktop's stack, Pango with HarfBuzz) behind the platform boundary's `shapeRun`/`drawGlyphs`
   (`docs/architecture/001-platform-boundary.md`). Everything above the boundary (BiDi, graphemes, line breaking,
   carets, layout) stays Lawh's and is the same on every OS. No HarfBuzz is bundled.
2. **Callbacks first.** Lawh asks Bayān for C callbacks (ObjC method IMPs taking `id`/`SEL`, a Win32 window
   procedure, COM vtables) before writing more polling workarounds: no new macOS IME or accessibility features
   on the hidden input view, and no Windows or Linux back end, until callbacks are on Bayān dev. Fixes to the
   existing macOS back end continue.

## Why

1. The macOS back end already shapes and draws with CoreText (the Swift host did too), the constitution said the
   opposite, and no decision recorded the change. The OS engine gives system font fallback, the user's fonts and
   native rendering with no binary cost; a bundled HarfBuzz costs binary size against the 2–3 MB budget and needs
   its own fallback and rasterizer. Rejected: committing to HarfBuzz before Windows and Linux (Neon's other option).
2. Without callbacks the back end polls every 0.1 s even when idle, breaking "zero work when idle"; IME candidate
   windows cannot be placed at the caret; accessibility is setter-only (no press, no set-value from VoiceOver);
   live resize cannot redraw; and a Win32 window cannot be created at all (the window procedure is a callback).
   Rejected: a per-OS C/ObjC trampoline shim (Neon's fallback if callbacks were more than 4–6 weeks away);
   callbacks are already on Bayān's list (`feat/callbacks-stateless`, coordination board 2026-12-10).

## Consequences

- Glyph caches key on font, glyph id and size as before; the font is the OS's font object.
- `shapeRun` gains a font description (family, weight, style, size, language) when a second OS back end or font
  styles land (work/todo.md, "shapeRun takes no font").
- Results differ slightly between OSes (fallback fonts, hinting); goldens are per OS, as native goldens already are.

## Revisit when

A target OS has no usable shaper, or the binary budget leaves room for a bundled one and cross-OS identical text
becomes a requirement.
