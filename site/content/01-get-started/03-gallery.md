# Run the gallery

The gallery is one window holding every Lawh control, with a language switch that changes the whole window live. It is the quickest way to see what Lawh does. From your Lawh checkout, on a Mac:

```sh
export BAYAN=$(bash scripts/install-bayan.sh)
bash scripts/gallery-macos.sh
```

The buttons along the top switch language, or use the shortcuts:

| Keys | Language |
|---|---|
| <kbd>⌘1</kbd> | English |
| <kbd>⌘2</kbd> | Arabic: the layout mirrors right to left |
| <kbd>⌘3</kbd> | Pseudo (long): accented, padded text that finds clipping |
| <kbd>⌘4</kbd> | Pseudo (RTL): English, laid out right to left |

Try Tab and Shift-Tab to move focus, the arrows in the list, and the menu, tip and dialog buttons at the bottom. Turn on VoiceOver (<kbd>⌘F5</kbd>) and every control is named.

## In English and Arabic

![The gallery in English](../../../docs/assets/screens/gallery-en.png)

![The gallery in Arabic, mirrored right to left](../../../docs/assets/screens/gallery-ar.png)

## Under the long pseudo-locale

Every message grows by up to double and gains accents, so text that would be clipped in German or Finnish shows up now, in English.

![The gallery in the long pseudo-locale](../../../docs/assets/screens/gallery-pseudo.png)

## The BiDi caret demo

`bash scripts/demo-macos.sh` opens a line of English with an Arabic run inside it. The arrow keys move the caret visually, the way the eye reads, across the direction change.

![The caret inside an Arabic run in English text](../../../docs/assets/screens/bidi-caret.png)

Add `--snapshot out.png --keys right,right` to render it to a PNG without a window.

## Where the code is

The gallery's loop is [src/demos/gallery/gallery.byn](../../../src/demos/gallery/gallery.byn), its strings are in [src/demos/gallery/locales/](../../../src/demos/gallery/locales/), and its entry point is [demo/gallery/main.byn](../../../demo/gallery/main.byn). It is a good second example after [your first window](02-first-window.md).
