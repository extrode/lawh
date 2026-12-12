# Plan 005: split the macOS backend out of `kit.platform`

Owner decision 2026-12-12 ("Yes, split"). Branch `feat/p3-ffi-platform`; P3 then merges on the Bayān v0.5.2 pin.

## Why

On v0.5.2, `@link(framework:, os: .macos)` only drops the link flag (Bayān spec §18). The extern blocks and their
callers are still compiled, so `kit.platform`, which holds `appkit.byn` and refers to `NativeHost` from `Platform`,
does not link on Linux: every test, demo and Midad build that imports `kit.platform` fails off macOS. Bayān has
proposed trapping stubs for 0.5.3 (owner undecided, no date). The Windows and Linux backends need the same separation
later, so the split stays after 0.5.3.

## Shape

- `kit.platform` keeps `Platform`, the stdio, scripted and fake backends, `PlatformOptions` parsing and a backend
  interface for a native host (window, shaping, events, present, image write, clipboard, pointer: whatever `Platform`
  calls on `NativeHost` today). It imports nothing Apple.
- A new module `kit.platform.macos` (`src/kit/platform/macos/`) holds `appkit.byn`, `NativeHost` implementing that
  interface, and the constructors that need it (`window`, `snapshot`, the options' native `open`).
- Only macOS entry points import `kit.platform.macos`: the demo mains, `driver/*` mains and
  `tests/platform-native.test.byn`. Everything else builds for linux-x64.

## Checks

- `bayan test` (v0.5.2 macos-arm64) all pass; `scripts/demo-check.sh`, `scripts/check-goldens.sh` exit 0.
- A program importing `kit.platform` without `kit.platform.macos` links with `--target linux-x64`.
- The macOS demos build and their `--snapshot` output is byte-identical to before the split.
- laws-check, structure-audit.
