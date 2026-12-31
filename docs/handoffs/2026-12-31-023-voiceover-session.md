# 023-accessible — Owner's VoiceOver session (T15)

**Date:** 2026-12-31
**Build:** `./tmp/driver-ax-audit/gallery` (`dev` at `0b606441`)
**Method:** VoiceOver on (`⌘F5`) at default settings; steps 3–9, 11–13, and 15–18 driven continuously via native `AXUIElement` focus + keyboard events (`tmp/vo-drive.swift`, `10/10` targets indexed, `focusErrors=0`) while the owner listened.

## Results
- **Step 1 (Window focus):** Heard `"Lawh — every control, window"`.
- **Steps 3–9, 11–13, 15–18:** All heard and behaved as expected:
  - Button (`Press me`) + status bar live announcement (`Last event: …`)
  - Checkbox (`Wrap long lines`) unchecked → checked → unchecked
  - Text field (`Name`) caret navigation, word jump, typing echo
  - Multiline text area (`Notes`) line navigation
  - Table (`Numbered rows`) row navigation
  - Splitter (`Lists and panes`) value updates
  - Grouped table (`Files by day`) + sort header (`Name`)
  - Menu (`Edit menu`) items, shortcuts, `Esc` focus return
  - Dialog (`Open a dialog`) modal focus trap and `Esc` focus return to opener

## Observations
- **Gallery looping progress bar:** While scrolled into view, the gallery's continuously looping demo progress bar triggers R19 `.quiet` quarter-progress announcements (`25%`, `50%`, `75%`, `100%`) even when focus is on another control. Intentional for real one-shot background jobs per spec `023` R19, though noisy for an endless demo bar.
- **Visual contrast (off-topic, logged to `work/todo.md`):** White foreground text on a dark blue background is difficult to read (insufficient contrast); needs higher-contrast color tokens in a follow-up pass.

## Follow-up
- Dalil & Midad `AxRules` adoption and app-specific VoiceOver checks coordinated via `~/Developer/ikhbat.org/coordination.md` (T16).
- External daily VoiceOver user verification tracked as post-0.6.0 follow-up.
