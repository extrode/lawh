---
name: board
description: The coordination board shared with Bayān, Midad and Dalil. Use before asking another repo for something or working around a missing platform feature, before moving the Bayān pin, when blocked on another repo, after a merge, or when the user mentions the board or coordination.
---

# Coordination board

Use the `bayan-board` CLI (`~/.local/bin/bayan-board`) instead of reading or editing
`~/Developer/ikhbat.org/coordination.md` by hand. Never read the whole board file.

## Common commands

- **List active asks for Lawh (open + taken):**
  ```bash
  bayan-board list --to lawh --section active
  ```
- **List asks from Lawh:**
  ```bash
  bayan-board list --from lawh --section active
  ```
- **Add a new ask:**
  ```bash
  bayan-board add --from lawh --to <repo> --what "<what>" --why "<why>" --priority <NB|blocking|FYI>
  ```
- **Claim or finish an ask to Lawh:**
  ```bash
  bayan-board move --match "<substring>" --to <taken|done> --note "<branch/merge>"
  ```
- **Archive finished lines or search history (`coordination-done.md`):**
  ```bash
  bayan-board archive --match "<substring>"
  bayan-board search "<query>" --done
  ```

## Rules

- Start of work on an ask to Lawh: move it to `taken` with the branch; landed: `done` with branch/merge. Only the owner moves other lines.
- The board is not in git and other sessions edit it: always use `bayan-board` for atomic single-line changes.
