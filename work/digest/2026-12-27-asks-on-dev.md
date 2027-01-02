# Digest 2026-12-27: other apps' asks are on `dev`

## What changed
`dev` is pushed (`a81e37ea`), unreleased. For Dalil and Midad: idle memory leaks fixed, native-looking switches,
column header hover, drag distance, snapshot scale, a no-draw `Platform.fake`, macOS date and number formats, images
from clipboard and drop, Arabic/English isolation in the text view, a text view that keeps its line cache. Nine board
lines are marked done. A `scrollTo` fix for very long wrapped lines landed after (`b0f1eb50`, 3,391 tests pass).

## Verified
- Full suite → passes (3,387 on the last branch merged). l10n, demo, goldens, look, panics, build checks → pass on `dev`.
- Laws → all 36 enacted hold (run before the last merge, the text view isolation).
- Not verified: nothing here has been tried in a real window.

## Open
- Spec 020 (standard controls), `feat/020-controls`: T35–T37 need your mouse, keyboard and eyes.
- Midad's 150 MB idle is not reproduced here (59 MB visible). Bayān still leaks some strings; asked on the board.
- Neon's first worker fails with a locked browser profile, so one review went to a Claude reviewer.

## Next
The next Markdown slice (L4, hidden ranges) and the Windows start.

## Questions
### 1. When can I take the screen for the spec 020 runs (about 30 min)?
- [ ] Any time you are away; I run them then (recommended)
- [ ] Only after you tell me
Meanwhile: the branch waits. Note:
Done: you allowed screen use in chat on 12-27; T35 and T36 are running.

### 2. Native macOS look (`docs/specs/024-mac-look/`, branch `docs/mac-look-spec`): its recommendations (pick any to accept)
- [ ] All four as written (recommended)
- [ ] Toolbar drawn by Lawh, no `NSToolbar` yet
- [ ] Control heights as macOS 26
- [ ] Popovers as real child windows
- [ ] System materials and drawn shadows; no imitation glass
Meanwhile: no look work starts. Note:

### 3. Markdown editing for Midad (L4, L5, L7) before the native look and Windows?
- [x] Yes, keep going on it (recommended: an app is waiting)
- [ ] No, look and Windows first
Meanwhile: L4 starts. Note:

### 4. A visible but unchanging window keeps two drawing buffers. Free one (about 22 MB)?
- [ ] Keep both (recommended: first redraw stays instant)
- [x] Free one after a few idle seconds
Answer: owner, in chat: "Assist Midad in this". Free the spare buffer; queued as the next job.
Meanwhile: both kept. Note:

### 5. Spec 020 radio buttons: keep arrows in one Tab stop? (AppKit gives each radio its own Tab stop; arrows do nothing)
- [x] Keep ours: one stop, arrows move (recommended: as on Windows and the web)
- [ ] Follow AppKit
Meanwhile: ours kept. Note:

### 6. Spec 020 T37: look at the gallery pictures (`tmp/review-020/index.md`); combo box now closes on Tab as AppKit does
Answer:
Done: T36 (`816a66bc` on `feat/020-controls`); T35's three scripts pass on screen (`ce9c034a`).

### 7. T35: accept the remaining VoiceOver-tree differences from the Apple twins (extra button in search and combo fields, "Budget, edited", switch label read separately, list/table/grid roles)?
- [ ] Accept: name them in spec 020 and tick T35 (recommended)
- [ ] Fix the control ones first
Meanwhile: T35 unticked, the branch waits. Note:
