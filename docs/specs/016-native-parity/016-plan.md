# 016 plan — Native parity
Spec `016-spec.md`, tasks `016-tasks.md`.

## Layout
- `native-twins/<os>/` holds the twins and the probes that read them. `native-twins/macos/shared/twin.swift` holds the
  flags, the catalog reader and the scripted run; each twin's `main.swift` is only its content view.
- `native-twins/macos/tools/parity-probe.swift`: `ax <pid>` (tree as `role|label`), `diff <a> <b>` (look),
  `idle <pid> <s>` (CPU time via `proc_pid_rusage`).
- `scripts/parity-check-macos.sh`: builds the gallery, the twins (`native-twins/macos/build.sh`) and axprobe, then
  measures. Reuses perf-check's 3,103-event script and driver-resize's real drag (`scripts/ax/axprobe.swift drag`).

## Phases
1. **macOS slice** (this branch): spec, both macOS twins, the harness, the AX dump and diff, a first table. Report
   only.
2. **macOS rules**: behavior scripts (keys, mouse, editing, IME, menus) with end-state checks; AX per-node attributes;
   steady numbers (repeated runs, quiet machine); set R7's ratios; the `parity` gate in release-check (R8).
3. **Linux**: GTK 4 and Qt 6 twins, `parity-check-linux.sh` (Xvfb or a real session, AT-SPI dump, `perf` and `/proc` numbers).
4. **Windows**: Win32 + Direct2D/DirectWrite/DirectComposition twin (C++), UI Automation dump, ETW or `GetProcessTimes` numbers.

## Risks
- Twins drift from the gallery. Mitigation: shared catalogs, the AX diff in every run (spec R6).
- Noise: the per-event numbers subtract a launch median; small costs (scroll) sit inside the noise. Phase 2 measures
  inside the app (event timestamp to frame shown) as Lawh's `live` lines do.
- A synthetic event a toolkit ignores (SwiftUI scroll) measures nothing; phase 2 posts real CGEvents to the pid.
