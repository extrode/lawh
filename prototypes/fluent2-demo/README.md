# Fluent 2 control comparison

One macOS Lawh window shows today's built-in drawn controls, the same Lawh controls dressed in Fluent 2, and real AppKit controls. The AppKit column reuses the [native-controls prototype](../native-controls/) bridge (the linked Bayān sources are shared, not copies). A dash means the bridge has no corresponding view. Use **Dark appearance** to switch all three columns, or start with `--dark`. The two drawn sliders each drive their own progress bar.

From the repository root, with pinned Bayān 0.5.8:

```sh
export BAYAN="$PWD/tmp/bayan/bayan-0.5.8-macos-arm64/bayan"
"$BAYAN" check .
"$BAYAN" build prototypes/fluent2-demo/main.byn -o "$TMPDIR/fluent2-demo"
LAWH_OFFSCREEN=1 "$TMPDIR/fluent2-demo"   # runs until closed; omit the variable only for a visible window
```

To capture a mixed light/dark pair and quit, without ordering the app on the visible screen (the PNG checks use Python 3 with Pillow):

```sh
prototypes/fluent2-demo/check.sh "$TMPDIR/fluent2-demo" "$TMPDIR/fluent2-evidence"
# Or capture one appearance without Python/Pillow:
LAWH_OFFSCREEN=1 "$TMPDIR/fluent2-demo" --capture "$TMPDIR/fluent2-light.png"
LAWH_OFFSCREEN=1 "$TMPDIR/fluent2-demo" --dark --capture "$TMPDIR/fluent2-dark.png"
```

Use `--capture`, not the kit's `--snapshot`: the latter has no window for AppKit subviews. The smoke test checks the PNGs and the bridge's first button hit target, not on-screen input or VoiceOver.

After editing `fluent2.css`, run `prototypes/fluent2-demo/compile.sh` (`--check` verifies the generated sheet is current). The stylesheet compiler expands the palette into rules scoped to the middle column and its menu. The dark destructive text uses a lighter red than light mode for AA contrast on the dark card, including hover and press.
