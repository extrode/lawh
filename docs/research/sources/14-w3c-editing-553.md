Source: https://github.com/w3c/editing/issues/553
Title: Specify basic bidirectional caret navigation invariants (avoid traps, loops, and non-editable entry) · Issue #553 · w3c/editing · GitHub
Fetched: 2026-12-19T06:52:11.062Z

## Repository navigation

# Specify basic bidirectional caret navigation invariants (avoid traps, loops, and non-editable entry) #553

[New issue](https://github.com/login?return_to=https://github.com/w3c/editing/issues/553)
Copy link

[New issue](https://github.com/login?return_to=https://github.com/w3c/editing/issues/553)
Copy link

Backlog

Backlog

[Specify basic bidirectional caret navigation invariants (avoid traps, loops, and non-editable entry)](https://github.com/w3c/editing/issues/553#top)#553

Copy link

## Description

[OmerMor](https://github.com/OmerMor)

opened [on Nov 29, 2026](https://github.com/w3c/editing/issues/553#issue-6685557632)

Issue body actions

Keyboard arrow-key movement in mixed LTR/RTL content is not fully

specified across engines, and visual-order vs. logical-order behavior

intentionally differs (see [w3c/selection-api#357](https://github.com/w3c/selection-api/pull/357)).

However, users hit clear caret traps in current engines regardless of

whether they expect visual or logical order:

- Bouncing between two lines when pressing one arrow key repeatedly

across blank, digit-only, or opposite-script `unicode-bidi: plaintext`

paragraphs (observed in Chrome and Firefox; in Safari 26.6.2, blank

``, digit-only, and opposite-script paragraphs cross cleanly,

and only an empty plaintext `

` bounces).

- Entering inline `contenteditable="false"` spans (Chrome with the

default-off `BidiVisualOrderCaretMovement` flag,

[https://crbug.com/499819853](https://crbug.com/499819853)) or getting stuck before them inside an

embedded opposite-direction run (Safari 26.6.2,

[https://bugs.webkit.org/show_bug.cgi?id=333411](https://bugs.webkit.org/show_bug.cgi?id=333411); not reproduced in

Safari 27.3 beta).

- Failing to move/shrink backward across `\n` in `` on

Ctrl+Left / Ctrl+Shift+Left (Chrome, [https://crbug.com/490801763](https://crbug.com/490801763),

also affects plain LTR text).

- Hanging WebDriver actions on ArrowLeft at the start of an RTL line in

an LTR plaintext `` (Safari 26.6.2,

[https://bugs.webkit.org/show_bug.cgi?id=333410](https://bugs.webkit.org/show_bug.cgi?id=333410); not reproduced in

Safari 27.3 beta).

Proposal / question for the Editing WG:

Should we document a minimal set of order-agnostic invariants for

horizontal arrow-key navigation (and matching tentative WPTs)?

- Caret and selection anchor stay inside the editing host and never

enter `contenteditable="false"` from editable content.

- Repeated presses of one horizontal arrow key make progress to the far

edge without stopping early, skipping intermediate paragraphs/runs, or

looping (allowing a DOM boundary offset to be visited twice in visual

engines, once per affinity). Across `unicode-bidi: plaintext`

paragraphs with different resolved directions, this explicitly rules

out per-paragraph logical arrow mapping when it oscillates.

- Left and Right from a collapsed caret do not move to the same DOM

position, and pressing one arrow then the opposite returns to start.

- Shift+Arrow keeps the anchor fixed and shrinks back to collapsed when

reversed (compatible with both visual Shift+Arrow and Firefox's

default logical Shift+Arrow).

Tentative WPT CL in review: [https://crrev.com/c/8877244](https://crrev.com/c/8877244)

## Activity

[Sign up for free](https://github.com/signup?return_to=https://github.com/w3c/editing/issues/553)**to join this conversation on GitHub.** Already have an account? [Sign in to comment](https://github.com/login?return_to=https://github.com/w3c/editing/issues/553)

## Metadata

## Metadata

### Assignees

No one assigned

### Labels

No labels

No labels

### Type

No type

### Projects

No projects

### Milestone

No milestone

### Relationships

None yet

### Development

No branches or pull requests

## Issue actions

-