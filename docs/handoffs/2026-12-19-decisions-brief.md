# Decisions waiting on you (2026-12-19)

**Answered 2026-12-19 evening (owner):** §1 is settled by decision 010 (logical caret, no split caret; in the build).
§3: L055 enacted; L054 enacted for Lawh order, its system-order half split into L057 (proposed, needs each
platform's machine); L056 needs its proof tests first (`/prove`), then it is enacted. §4: done, the Linux gate runs
on ghosthive; bt01 and WSL on the two Windows machines are spare Linux hosts. §5: the owner needs more time on the API.

The analysis is Neon's, checked against the code. Each item ends with the default I'll use if you say nothing.

## 1. TextField split caret (spec 015 R3/R4)

**What spec 015 wants:**
- **R3:** where left-to-right and right-to-left text meet, one byte has two places on screen, so draw **two carets**: a full one and a small one.
- **R4:** arrows that reach a line's edge cross to the next or previous line, following the paragraph's direction. On an empty line too.

**What the native fields do, as our tests record them:** take `ab سلام cd`. Its bytes are `ab ` = 0–3, `سلام` = 3–11 (drawn right to left), and ` cd` = 11–14.
- Pressing → from `ab|` jumps to byte 11, the visual left of the Arabic. It then walks the Arabic backward (9, 7, 5, 3) and lands on ` |cd`.
- ← retraces that path exactly.
- There is always one caret. That's `tests/edit-mac`, `edit-gtk` and `edit-windows`, plus `ui-caret.test.byn:21`.

**The conflict:** the branch draws two carets and changes where some arrows land. It rewrote the assertions that record native behavior, and 4 caret-demo tests failed.

**Options:**
- **(A) Spec 015 everywhere:** rewrite the native tests.
- **(B) Native on each platform:** drop R3/R4.
- **(C) Hybrid (Neon recommends this, and so do I):**
  - keep each OS's native arrow path, which protects spec 016 parity;
  - take R4's empty-line edge fix;
  - draw the split caret only where the OS does (macOS, GTK; not Windows).

**Default:** C. The held branch is redone as C, not merged as it is.

## 3. Laws L054–L056

Enacting a law adds a test that must stay green forever; a red one blocks merges.

- **L054: sorting text agrees with the language's own sort rules.** "file2" comes before "file10", and accents sort the way the language expects. When two names would compare equal, their raw bytes break the tie, so the order is never random.
  - *Bug it prevents:* a file manager listing "file10" above "file2", or two names swapping places on every refresh.
  - *Recommendation:* reword it so it states the order the user sees, then enact.
- **L055: the order the grid keeps equals a fresh sort.** After any mix of appends, renames, filters and reversals, the rows are in exactly the order a sort from scratch would give.
  - *Bug it prevents:* while a big folder is still loading, a rename leaves a row missing, doubled or out of place.
  - *Recommendation:* enact it, folding in L041, which it covers.
- **L056: a re-sort doesn't lose your place.** After a re-sort, filter or stream, your selection, active row, scroll position and open cell edit stay on the same rows.
  - *Bug it prevents:* you're typing in Bob's cell, a re-sort fires, and your caret jumps to Alice's row or your typing vanishes.
  - *Recommendation:* enact it first. It's the most visible of the three.

**Default:** none. Laws are enacted only when you say so.

## 4. Why `LAWH_LINUX_HOST`

- **What it does:** the release check copies the repo to a Linux machine over ssh and runs the whole test suite there, with a 4 GB memory cap (`scripts/linux-check.sh`).
- **Why the Mac can't do it:** the Mac already **compiles** for Linux (`build-check.sh`), but it can't **run** a Linux program. Compiling proves the code builds; running proves it works. The bugs that only show when running are:
  - file saving (Linux rename and fsync rules);
  - Linux system paths and libc differences;
  - the Linux platform code;
  - the memory cap.
- **What you'd provide:**
  - one ssh name for a Linux x64 box with rsync, Bayān 0.5.6 and Zig 0.17;
  - no GTK and no display, since the tests run headless;
  - I can do the install once you give me the host.
- **Cheapest ways to get one:**
  - **Lima VM on this Mac:** free. It's x64 run through Rosetta on the M1, which is fast enough.
  - **A small cloud VM:** about $5 a month, native x64.
  - **Any old PC on your network:** free, native.

**Default:** the gate stays red and gets skipped. Linux is unproven until you pick one.

## 5. In plain terms

**5a. API option (a):** apps name things and actions, instead of keeping widget handles and matching strings.

```
// today
app.greet = ui.button(Text.verbatim("Greet"), to: app.page)
if e.key == "press" && e.source == Access.key(app.greet) { … }
// option (a)
v.button("Greet", for: .greet)
case .greet: v.setText("answer", to: $"Hello, {v.text("name")}!")
```

- **Size:** the example app shrinks from 189 lines to about 75, once Bayān 0.5.8 lands.
- **"Additive"** means today's calls keep working; (a) is a layer on top of them.
- **Cost:** about 240 lines in the kit.
- **Risk:** a mistyped id string isn't caught by the compiler.

**Default:** yes, added on top. Use `with:`/`into:` labels after Bayān 0.5.8.

**5b. Text view choices:**

1. **Tabs on wrapped rows keep their unwrapped width.**
   - *Example:* in `a⇥very_long_word⇥b`, if `⇥b` wraps onto row 2, that tab keeps the width it had on row 1 instead of snapping to row 2's tab grid.
   - *Why:* resizing never has to reshape text, so resize stays instant.
   - *Cost:* tab-aligned text that wraps can look slightly off.
   - Neon says native editors re-align tabs on each row. That's unverified.
   - **Default:** keep it, and revisit if Midad shows it looks wrong.
2. **Copying several selections joins them with newlines.**
   - *Example:* three carets on `foo`, `bar` and `baz` copy as `foo⏎bar⏎baz`.
   - Pasting 3 lines into 3 carets puts one line at each caret. Any other paste puts the whole text at every caret.
   - That's what VS Code, Sublime and Zed do.
   - **Default:** keep it.
3. **Correction:** my digest said ⌥⌫, but the key is **⌃⌫**. ⌥⌫ is delete-word and is unaffected.
   - On a Mac, ⌃⌫ deletes only the last accent or mark: `é` (e + ´) becomes `e`, and `بَ` (ba + fatha) becomes `ب`.
   - The new text view deletes the whole letter instead: `é` and `بَ` both disappear.
   - The older TextField already does the native thing, and that code can be reused.
   - **My recommendation:** match the Mac, which is a small change. Arabic diacritics make this matter more than it does in English.
   - **Default if you say nothing:** the whole letter, for now.

**5c. VoiceOver on large files.**
- **The limit:** for files over 1 MB, VoiceOver sees about 1 MB of text around what's on screen, not the whole file. Files under 1 MB are unaffected. On a 50 MB log:
  - VoiceOver's rotor and its find only search that 1 MB;
  - braille or script tools that read the whole value get 1 MB;
  - "read all" can pause, or be off by a line, when it crosses the edge of that window, for one frame.
- **Why:** macOS asks for the text synchronously, from inside a callback where Bayān 0.5.x can't reach the app's data.
- **Fix:** Bayān's planned `lend`, which is task 018 T20c.

**Default:** ship with the 1 MB window now, and lift the limit when `lend` lands.
