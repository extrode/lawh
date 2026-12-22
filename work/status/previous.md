# Previous Task: Midad's text view blockers, headless half

**Status:** COMPLETED 2026-12-22 on `feat/midad-text-view`

- Highlighting: `styles` and `marks` (T15, T16 without ghost text and inlays).
- Scrolling: bars, sideways, held-drag autoscroll (T13 without rubber band and momentum); lines over 64 KB now paint.
- Clipboard in pieces (T12c without cross-app drag); accessibility mirror (T20a); `TextEditRequest.command`.
- Neon review of the merge: a cut could lose text when the clipboard refused it; fixed, with a test.
- The default look regenerated: grid group headers get their header color.
