# Mixed native controls prototype (macOS)

This is a prototype, not a kit feature. It puts nine real AppKit controls beside drawn Lawh controls in a Lawh window. Ordinary windows don't opt into its AppKit event target.

From the repository root, with `$BAYAN` set to Bayān 0.5.8:

```sh
"$BAYAN" run prototypes/native-controls/main.byn
```

Tab and Shift-Tab traverse both columns in row order, wrapping at the ends. The AppKit text and search fields handle ⌘Z, ⇧⌘Z, ⌘X, ⌘C, ⌘V, and ⌘A independently of the drawn fields. Compare the raw Lawh menu with the repaired one (which hides covered native controls), and scroll the slider row to see clipping.

For an off-screen check, with no posted input and a private test pasteboard:

```sh
"$BAYAN" build prototypes/native-controls/main.byn -o /tmp/lawh-native-controls
prototypes/native-controls/check.sh /tmp/lawh-native-controls /tmp/lawh-native-controls-evidence
```

The smoke test checks the mixed focus ring and the edit actions with in-process events. It does not verify active-window hardware delivery, VoiceOver integration, IME or shortcut behavior across keyboard layouts. The prototype does not reconcile the native and drawn accessibility trees or their mixed-direction caret positions. See the [research notes](../../docs/research/native-controls-spike-2026-12-28.md).
