# Releases

Lawh follows semantic versioning. Until 1.0, any 0.x release can change the API. The full record, every change with its details, is in [CHANGELOG.md](../../../CHANGELOG.md).

## Next

Being built now, on the way to 0.2:

- The rest of the UI test kit: step values you can build and replay, fuzzing with automatic shrinking, a failure when the app hangs, and the whole accessibility tree in a test.
- Much less memory per event: a native window driven through 3,103 events leaks 0.56 MB, down from 23.8 MB, and peaks at 27 MB.
- Lawh's own strings (OK, Cancel, the Edit menu) in Arabic.
- Performance gates for memory and speed, checked at every release.

After that, 0.3 brings a table, tabs, menus, a command palette and theming.

## 0.1.0 — 2026-12-18

The first release: a **macOS developer preview**, built and tested on Bayān v0.5.6. Pin it with `rev: "v0.1.0"`.

- **Native window.** AppKit, CoreText and CoreGraphics called directly through Bayān's FFI. No Swift, no helper process.
- **Controls.** Label, button, checkbox, text field and area, list (100,000 rows), scroll view and bar, split view, icon, image, canvas, progress and spinner, status bar, commands, menus, tips and dialogs, alerts and file panels. A default look that follows light and dark, contrast and accent color.
- **Text.** Unicode BiDi, OS shaping, a visual caret, and each platform's own editing keys and mouse behavior. Dead keys, the emoji picker and input methods on macOS.
- **Localization.** Fluent catalogs compiled to typed accessors, CLDR plurals and numbers, fallback chains, XLIFF 2.0, mirrored layout, live language switching, and the `en-XA` and `ar-XB` pseudo-locales.
- **Responsiveness.** A time budget for every handler, a hang watchdog, background tasks with cancel and replace policies, a busy indicator, and atomic file saves.
- **Styles.** A strict CSS subset, logical properties only, compiled ahead of time, with an error for anything it would otherwise ignore.
- **Testing.** Headless UI tests with `UiTest.live` (a preview), and real-window scripts with `--ui-script`.
- **Linux and Windows.** The library and its headless tests build and pass on Linux; on Windows only the core builds so far. No window opens there yet.

[Get started](../01-get-started/01-index.md) with 0.1.0.
