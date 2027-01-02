# Digest 2026-12-27: Windows start is planned

## What changed
`docs/specs/022-windows-window/022-plan.md` (proposed; `d2cbd6f0` on local `dev`): what works on Windows, what waits
on Bayān, five slices, the first a window spike on `wlt1`. L4 (hidden text for Markdown) is now on `dev` too (3,415 tests pass).

## Verified
- From repo evidence: the windowless kit passed on `wlt1` at the 0.4.1 release (3,217 passed, 48 skipped).
- Not verified: no new run on `wlt1`; whether `sy` can start a task in `agent`'s session without a password.

## Open
- Bayān's second worker thread panics on Windows (0.5.8 and dev): blocks background work for Dalil and Midad there.

## Next
L5 (images under a line). Nothing on Windows is built until you answer W1.

## Questions
### W1. Start Windows slices now, or wait for 0.7?
- [x] Start slices 1–5 now; promise Windows only at 0.7 (recommended)
- [ ] Wait
Meanwhile: nothing built. Note:

### W2. Which `wlt1` session may run unattended? (slice 1 needs it signed in and unlocked)
- [x] `agent`, signed in at the screen (recommended)
- [ ] None yet
Meanwhile: no on-screen Windows runs. Note:

### W3. Ask Bayān for a date on Windows worker threads?
- [x] Yes, for the release after 0.5.9; if it slips, 0.7 is a preview for apps without background tasks (recommended)
- [ ] No
Meanwhile: not asked. Note:

### W4. Approve spec 022 with its decisions D1–D6?
- [ ] Yes (recommended)
- [ ] Changes, see note
Meanwhile: stays proposed. Note:

### W5. Add Japanese, Pinyin and Korean input for `agent` on `wlt1` (needed before slice 5)?
- [x] Yes (recommended)
- [ ] No
Meanwhile: not added. Note:
