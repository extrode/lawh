# 015 — Owner answers to the 2026-12-20 decisions memo

Memo: `docs/handoffs/2026-12-20-owner-decisions.md` (Neon reviewed). Answers given by the owner, in substance.

- **1 Handlers: A, pure actions in L1.** No state in the core `View<Action>`. Closures are deferred until after the D1
  gate. If pure UI wiring shows up in the ports, add one `do: KitAction` overload, and only when a real screen needs
  it. Closures later, if ever, as an opt-in adapter, after checking handler lifetime.
- **2a** L1 starts after the current Dalil batch, with D4 units (013) settled first.
- **2b** The D1 proof gate runs right after L1 lands. Fix the measurement method before porting.
- **3** Tag 0.2.0 after tonight's batch, gated on the drag fix and green checks. Don't hold 0.2.0 for L032 if it
  slips.
- **4** Dalil order: clean/dark file list → Open With, Share, Services, tags → sidebar drops, Help menu, scrolling
  menus → group headers, icon view.
- **5** Grid colors, stripes and lines from the stylesheet. Row height and text size in code, with the **default
  row height derived from the font size**.
- **6a** Row lines in `.rows` grids: off. **6b** Hovered tab: faint tint. **6c** Current gutter number: always
  tinted, dimmer without focus. **6d** Cut items at **40–45%** (check in dark mode); hidden at 50% stays.
- **6e** Menu direction follows the menu's text: mostly Arabic (or all) → full right to left; mostly left-to-right
  text (English) → full left to right, with Arabic items start-aligned at the left like the rest (as the first, left
  context menu of the 2026-12-20 visual pass, #4). Icons line up in one column at the start edge.
- **6f** Arabic menu names look right; diff against AppKit's own Arabic strings where in doubt.
- **6g** Arabic app on an English Mac: OK. **6h** Header sorts on mouse up: OK.
- **7a** No "+" from other apps until accepted: OK.
- **7b** In-app drag: same volume = move; other volume = copy, with "+"; **⌥ forces copy, ⌘ forces move.**
- **8** Real notifications in bundles; Dock bounce and badge in dev runs. Add **`bayan bundle --dev`** (an ad-hoc
  signed `.app`) so notifications can be tested. That command is Bayān's; asked on the board, with a Lawh script
  meanwhile.
