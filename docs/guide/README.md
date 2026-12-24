# Writing your first Lawh app

A guide for people who know some programming and have seen neither Bayān nor Lawh. It builds one small app, a reading list,
a step at a time. Lawh is a UI kit: it draws windows, buttons, lists and text. Bayān is the language it is written in, and
the one you write your app in.

It covers the app API of 0.4 (`View`, `Controls`, typed handles). Real windows open on macOS only for now; the headless runs
and the tests need no window.

| | Chapter | You learn |
|---|---|---|
| 1 | [A window with one button](01-first-window.md) | The project's files, running it, running it without a window |
| 2 | [Controls, handles and actions](02-controls-and-actions.md) | `View`, `Controls`, `act` then `refresh`, handles to what is gone |
| 3 | [Showing state](03-showing-state.md) | Plain fields, what `refresh` costs, when a `Cell` helps |
| 4 | [Layout, styles and themes](04-layout-and-styles.md) | Rows, columns, splits, scrolling, `24pt`, your own sheet |
| 5 | [Lists and tables](05-lists-and-tables.md) | `Keyed`, `Rows`, a search field that leads a list, `Grid` |
| 6 | [Dialogs, menus and parts](06-dialogs-and-parts.md) | A part of a window with its own state and actions |
| 7 | [Commands and keys](07-commands-and-keys.md) | `mod+s`, the menu bar, who gets a key |
| 8 | [Background work](08-background-work.md) | `Jobs`, canceling, saves that must finish, progress |
| 9 | [Text for people](09-text.md) | Message catalogs, Arabic, what users type |
| 10 | [Testing without a screen](10-testing.md) | Finding controls, `settle`, tree goldens, random use |
| 11 | [Accessibility checklist](11-accessibility.md) | What the kit does and what is left to you |
| 12 | [Compiler errors](12-compiler-errors.md) | The errors you will meet and what to do |

Read 1 to 3 in order: the rest stands on them. After that, take what you need.

Every piece of code here is quoted from a program in [samples/](samples/), one folder a chapter, that compiles and runs. Read
the whole file when a quote leaves you wondering what is around it. `// …` in a quote marks lines left out.

For people who work on Lawh: `bash scripts/guide-check.sh` checks the quotes and the samples, and [api-notes.md](api-notes.md)
lists what was hard to explain, and what might be done about it.
