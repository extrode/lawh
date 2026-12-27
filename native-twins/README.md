# native-twins

The gallery's first page rebuilt in each OS's own toolkit, so Lawh can be measured against what the OS would draw
(spec 016, `docs/specs/016-native-parity/`). Not part of the library; nothing here is shipped.

| Path | Holds |
|---|---|
| `macos/shared/twin.swift` | Flags, catalog reader, window and scripted run both macOS twins share |
| `macos/appkit-gallery/` | The AppKit twin (Swift) |
| `macos/swiftui-gallery/` | The SwiftUI twin, hosted in an NSWindow |
| `macos/tools/parity-probe.swift` | AX tree dump, image diff, CPU at idle |
| `macos/tools/keys-probe.swift` | What each key does to real AppKit controls in a key window (spec 020 R23, R26, R57, R60) |
| `macos/build.sh` | `swiftc -O` builds of all three into `tmp/parity/`; no Xcode project |
| `linux/`, `windows/` | Later: GTK 4 and Qt 6; Win32 + Direct2D/DirectWrite (C++) |

Rules:
- A twin's texts come from `src/demos/gallery/locales/*.ftl`; never copy a string into a twin.
- A gallery change that adds, removes or renames a control changes the twin in the same branch (the AX diff of
  `scripts/parity-check-macos.sh` shows the drift).
- Twins take Lawh's flags (`--size`, `--snapshot`, `--ui-script`, `--log-events`) plus `--locale en|ar` and
  `--quit-after-frames N`; see the header of `macos/shared/twin.swift`.

Run:

```sh
bash native-twins/macos/build.sh
tmp/parity/appkit-gallery --locale ar                       # a window
tmp/parity/swiftui-gallery --snapshot tmp/parity/s.png      # a PNG, then quit
caffeinate -dimsu bash scripts/parity-check-macos.sh        # the table (awake, unlocked screen; needs bash 4+)
```

First table, 2026-12-18, MacBookPro18,2, macOS 26.6.2, Bayān 0.5.6, a loaded machine (load average 20–40 from
other sessions), so read the ratios, not the times:

| metric | Lawh | AppKit | SwiftUI | L/AppKit | L/SwiftUI |
|---|---|---|---|---|---|
| launch, first frame, quit (ms, median 5) | 299 | 311 | 415 | 0.96 | 0.72 |
| peak footprint at launch (MB) | 27.6 | 25.1 | 28.8 | 1.10 | 0.96 |
| 3,103-event run (ms) | 2449 | 1226 | 1826 | 2.00 | 1.34 |
| 3,103-event run peak footprint (MB) | 28.3 | 40.9 | 43.6 | 0.69 | 0.65 |
| typing, per key (ms) | 4.88 | 2.28 | 10.45 | 2.14 | 0.47 |
| scripted resize, per size (ms) | 2.06 | 6.58 | 9.35 | 0.31 | 0.22 |
| live resize, drag to frame (ms, median) | 5.3 | 12.5 | 13.5 | 0.42 | 0.39 |
| CPU at idle over 5 s (ms) | 13.3 | 0.4 | 14.3 | 33 | 0.93 |

A second run under heavier load put Lawh at 3.9× AppKit on the long run, 4.2× on typing and 1.3× on live resize.
Scrolling is not in the table: the per-scroll cost is smaller than the launch noise, and SwiftUI ignores the synthetic
scroll (spec 016 T9). Look: mean channel difference from Lawh about 4.5 % for both twins in both locales. AX
(`role|label`): AppKit 55 lines the same, 19 Lawh only, 16 twin only.
