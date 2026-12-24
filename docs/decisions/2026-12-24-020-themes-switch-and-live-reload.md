# 020 — Themes change while the app runs; CSS is still compiled outside it

Date: 2026-12-24. Status: accepted (the owner's answer to `tmp/questions.md`, question 5). Constitution, "Stack constraints".

## Context

Should an app load a CSS file while it runs? The owner: "keep the rule for now but I do want live reload later so at least the
designers can see their changes right away without waiting for rebuild. Also want the user to be able to quickly change
theme without reloading the app."

## Decision

- An app never parses CSS. `feat/theme-css`, which did, stays unmerged.
- **Changing theme** (0.4): an app has several compiled sheets and swaps them with `Ui.setSheet`. No restart, and typed text,
  focus and scroll places stay.
- **Live reload** (0.5): for development builds only. A tool beside the app watches the CSS, compiles it and hands over the
  compiled rules as data; the app reads the data. An error keeps the last good look and is shown by the tool. A release build
  has no code for it.
