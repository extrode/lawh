# The proof gate, Midad's port (spec 019)

Method: `docs/specs/019-app-api/019-spec.md`, "The proof gate", unchanged. Written before any code: this section.

## What is ported

Midad `fe85d83` (branch `dev`), read with `git show`, never edited.

- **The spec says "Midad's find bar".** At that commit the find prompt (⌘F) is text in Midad's own status bar:
  `src/window/window.byn:4260` builds a prompt line and `src/window/textview_window.byn:1928` puts it in the bar's label. It
  has no field, button or list of its own, so it says nothing about an API for controls.
- **Ported instead: find in files (⇧⌘F)**, the find screen made of kit controls. `src/window/folder-find.byn` (642 lines): a
  dialog with a field, four option buttons, a pool of 18 result rows under file headings, an empty line and a tally.
- Its driver, `handleFinder` (`textview_window.byn:1193`), and the option logic, `isFindOption` and `toggleFind`
  (`window.byn:4372`, `4375`).
- Left out: `patternProblem` (`window.byn:4346`), which only the status bar's prompt uses (the dialog has its own line for
  a broken pattern); `soughtText`, which reads the editor's selection; the other panels of Midad's window.
