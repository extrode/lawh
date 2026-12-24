---
name: board
description: The coordination board shared with Bayān, Midad and Dalil. Use before asking another repo for something or working around a missing platform feature, before moving the Bayān pin, when blocked on another repo, after a merge, or when the user mentions the board or coordination.
---

# Coordination board

`~/Developer/ikhbat.org/coordination.md`. Never read the whole file. List the `Key:` legend and the open and taken
asks to Lawh:

```bash
awk '/^## /{d=/Done/} /^- /{p=!d&&/→[^:]*lawh/} /^Key:/ || p&&/^(- |  )/' ~/Developer/ikhbat.org/coordination.md
```

Before chasing or adding an ask of Lawh's own, list those too: swap `/→[^:]*lawh/` for `/lawh →/`.

- Finished lines: `coordination-done.md` beside it; search with `rg`, never read it whole.
- A new ask is one short line under `## Open`: `YYYY-MM-DD lawh → to: what — why — blocking|not blocking`.
- Start of work on an ask to Lawh: move it to Taken with the branch; landed: Done with branch/merge. Only the owner moves other lines.
- The board is not in git and other sessions edit it: change single lines, never rewrite the file.
