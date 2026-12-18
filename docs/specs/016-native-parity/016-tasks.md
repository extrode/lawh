# 016 tasks — Native parity
Spec `016-spec.md`, plan `016-plan.md`.

## Phase 1 — macOS slice
- [x] T1 Spec, plan, tasks.
- [x] T2 `native-twins/macos/shared/twin.swift`: flags (R3), catalog reader (R2), window, scripted run, snapshot,
  `live` lines.
- [x] T3 AppKit twin (`appkit-gallery`), English and Arabic.
- [x] T4 SwiftUI twin (`swiftui-gallery`), English and Arabic. No stand-alone scroll bar in SwiftUI.
- [x] T5 `parity-probe`: `ax`, `diff`, `idle`.
- [x] T6 `scripts/parity-check-macos.sh`: perf, look and AX table (R4, R5). Not in release-check.
- [x] T7 First table recorded in `native-twins/README.md`.

## Phase 2 — macOS rules
- [ ] T8 Behavior scripts with end-state checks: Tab order, arrows, word and line moves, click counts, drag select,
  dead keys and marked text, emoji insert, Edit menu, context menu.
- [ ] T9 Real CGEvents posted to the twin's pid (scroll reaches SwiftUI), and in-app event-to-frame times for typing
  and scrolling instead of (run − launch) ÷ events.
- [ ] T10 AX per node: actions, value, focused, frame; Lawh's text area as AXTextArea, canvas as AXImage (first diff).
- [ ] T11 Repeated runs, medians and spread; record two weeks of tables; set R7 ratios.
- [ ] T12 `parity` gate in scripts/release-check.sh (R8).

## Phase 3 — Linux
- [ ] T13 GTK 4 and Qt 6 twins, AT-SPI dump, `parity-check-linux.sh`.

## Phase 4 — Windows
- [ ] T14 Win32 + Direct2D/DirectWrite/DirectComposition twin (C++), UI Automation dump, `parity-check-windows`.
