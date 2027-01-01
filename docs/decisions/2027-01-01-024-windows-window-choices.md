# 024 — The Windows window: six choices of spec 022 (D1–D6)

Date: 2027-01-01. Status: D1–D3 accepted (owner note in spec 022, 2026-12-28); **D4–D6 proposed**, built as drafted
while the owner's answer to W4 (`work/digest/2026-12-27-windows-plan.md`) is open. Spec 022, "Owner decisions".

## Context

Spec 022 had six questions where Windows apps differ from each other or from Lawh on macOS. This records each choice,
why, and what of it is in the code at `a4d63a30`.

## Decision

| # | Choice | Why | In the code |
|---|---|---|---|
| D1 | The oldest Windows is 10 22H2; Mica only on 11 22H2 and later | The test box runs Windows 11, so Windows 10 is called untested until there is a Windows 10 machine | Mica from build 22621 (`title-bar.byn`) |
| D2 | Native menus go dark through uxtheme's undocumented ordinals 135 and 136, looked up at run time; without them the kit draws the menus | Windows documents no other way, and Notepad++ uses it | `WindowsMenu.applyLook`, from `setAppearance` only. Missing: the call when Windows' own theme changes, and the fallback (`showsMenus` does not look) |
| D3 | Text is anti-aliased in gray, not ClearType, for 0.7 | ClearType needs opaque pixels under it; damage and materials break that. Looked at again when OS controls stand beside drawn ones (decision 023) | Yes (`text.byn`) |
| D4 | On Windows a press while composing commits the text; macOS still cancels (spec 018 R16) | Windows apps do. Not recorded from an Edit control yet (T17) | In the state machine and its tests (`ime.byn`). The live window commits only when it loses the focus |
| D5 | The `folders` file panel picks folders only | `IFileOpenDialog` cannot pick files and folders together; an app offers two commands | Yes (`FOS_PICKFOLDERS`, `dialogs.byn`) |
| D6 | No menu bar when content is under the title bar; Alt or F10 opens the menus as one popup | `SetMenu`'s bar would sit under the app's own title bar; a drawn bar is a control of its own | No bar is attached (`host.byn`). Missing: the popup |

## Consequences

- No release says "Windows 10" without "untested" until D1's machine exists.
- If the owner changes D4, `ime.byn` and its tests change; D5, `dialogs.byn`; D6, a drawn menu bar is needed.
- The missing halves of D2, D4 and D6 are open work in T16 and T17.
