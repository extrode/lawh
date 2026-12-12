# 012 — Localization
Status: draft
Created: 2026-12-12

Inputs: owner requirement 2026-12-12 ("built-in localization so any program built on Lawh can support localization
… don't hard-code any string … one dictionary for English (en) overwritten by en-US or en-GB … setting the
localization itself should be a joy and easy … get it right from the beginning"). Recorded in `work/todo.md`.

## Problem
Lawh has no way to show text in more than one language. Kit controls and apps put their user-visible text in code,
so translating an app means editing code, and the kit's own words (menu items like Paste, accessibility
descriptions, dialog buttons) cannot be translated at all. Every app built on Lawh would re-solve plurals, number
and date formats and regional variants, and most would get them wrong. Retrofitting this later means touching every
control and every app, so it has to exist before the remaining controls are written.

## Goals
- Every user-visible word in the kit and in apps built on Lawh comes from a translatable catalog, never from code.
- A regional variant (en-GB, en-US, pt-BR, es-MX) holds only what differs from its language; everything else falls
  back to the parent, for every language.
- Translators handle plurals, gender and word order in the catalog, with no code change.
- Adding a string, adding a language and translating are pleasant: plain text, one line per message, readable diffs,
  mistakes caught at build time with file and line.
- An app switches language while running, and a translator sees catalog edits in a running app at once.
- Missing or untranslated text is found by tests, not by users.

## Non-goals
- Machine translation, and integration with a translation management service.
- Translating content an app loads at run time (documents, web data); this spec covers the app's own interface text.
- Fonts and shaping per script (spec 002 and the platform shaper already cover them).

## User stories
- As an app developer, I write `Save` once as a message, use it by name, and the build tells me if I misspell the
  name or pass the wrong arguments.
- As a translator for British English, I write only the messages that differ from English (colour, organise) and
  nothing else.
- As a translator for Arabic, I give all six plural forms of "N files" without asking a developer for anything.
- As a library author, my library ships its own messages; an app can reword any of them without forking it.
- As a user, I pick a language in the OS (or in the app) and every label, menu, tooltip, dialog and accessibility
  description follows, laid out right-to-left where the language is.
- As a tester, I run the UI suite in a pseudo-language and every untranslated or clipped label fails a test.

## Requirements
- R1 **No literal interface text.** Every text the kit or an app shows to a person or announces to assistive
  technology (labels, menu items, tooltips, placeholders, dialog text, accessibility names and descriptions,
  status messages, errors shown to users) is looked up by message name from a catalog. The kit's own text ships
  in the kit's catalog.
- R2 **Locale identity.** Locales are named by standard language tags (language, optional script, optional region,
  optional variant). The app follows the user's ordered OS language preferences by default and can override them.
- R3 **Fallback.** A locale's catalog may hold any subset of messages. Lookup walks from the most specific locale to
  its parents, then the base language, then the app's source language, following the published Unicode (CLDR)
  parent-locale data, so a script variant never falls back to a different script (Traditional Chinese never shows
  Simplified). The chain is the user's preference list, each entry expanded this way.
- R4 **Grammar in the message.** A message can take named arguments and select its wording on them: plural category
  (cardinal and ordinal, per CLDR rules for every language), gender or any app-defined choice, nested where a
  language needs it. Numbers, currencies, dates, times, durations, lists and relative times inside a message are
  formatted per locale.
- R5 **Pleasant authoring.** A catalog is a plain-text file per locale (per package), one message per entry, with
  comments for translators, readable by a non-programmer, diffable line by line. Adding a message is one entry in
  the source catalog and one use in code. No generated files are committed and no markup is written by hand.
- R6 **Build-time checks.** Using an unknown message name, or the wrong argument names or types, fails the build. A
  syntax error names file and line. A message missing from a locale, an entry no code uses, and a translation whose
  arguments differ from the source are reported per locale.
- R7 **Live change.** Switching locale while the app runs updates every visible text and re-lays the UI, including
  direction, with no restart. In development, saving a catalog file updates the running app (with the run-time
  styling reload of spec 011 T3p).
- R8 **Packages.** The kit and every library carry their own catalogs under their own namespace; names never collide
  across packages. An app can override any message of a library it uses, per locale.
- R9 **Direction and mixed text.** A right-to-left locale flips layout direction with no app code. Arguments inside a
  message (a file name, a user name) are isolated so mixed-direction text displays in the right order.
- R10 **Pseudo-locales.** Lawh ships a pseudo-locale that accents and lengthens every message (about 30–40%) and
  brackets it, and a right-to-left pseudo-locale. The UI test framework runs any suite under them and reports text
  that was not transformed (a literal) and text that is clipped or overflows its control.
- R11 **Never blank.** A message missing in every locale of the chain shows its name marked as missing in development
  builds and the source-language text in release builds; it is never empty and never crashes.
- R12 **Cost.** A lookup costs the same whatever the catalog size; catalogs not in the chain are not loaded; startup
  and frame budgets are measured before and after, and the overhead is reported (budgets: measure first).
- R13 **Exchange.** Catalogs can be exported to and imported from a standard format translation tools read, without
  losing comments or plural forms.

## Acceptance criteria
- R1: given the kit's control gallery under the accent pseudo-locale, when every control is shown and every menu
  opened, then every visible and announced text is transformed (no literal survives).
- R3: CLDR's parent data gives en-GB → en-001 → en and en-AU → en-001 → en (`parentLocales.json`, checked
  2026-12-12). Given catalogs `en` ("color") and `en-001` ("colour") and a user preference `en-AU`, then the message
  shows "colour"; with `en-GB` holding "colour" and no `en-001`, an `en-AU` user sees "color". Given `zh-Hant-HK`, a
  message present only in `zh-Hans` is not used.
- R4: given "{count} files" with all Arabic plural forms, then 0, 1, 2, 3, 11 and 100 each pick the CLDR form.
- R6: given code using a message name absent from the source catalog, then the build fails naming the name, file
  and line.
- R7: given a running app, when the locale changes from en to ar, then all text and the layout direction change
  within one frame budget and focus stays on the same control.
- R10: given a label with a fixed width, under the accent pseudo-locale its overflow is reported by the UI test.
- R11: given a name missing everywhere, then a development build shows it marked and a release build shows the
  source text.

## Law candidates
- L-a For every text the kit shows or announces, the text came from a catalog lookup (proved under the pseudo-locale:
  no untransformed string in any frame or accessibility tree of the UI suite).
- L-b For every locale chain and every message name in the source catalog, lookup returns a non-empty string.
- L-c For every locale catalog, every translation uses exactly the arguments its source message declares.
- L-d After any sequence of locale changes, the visible UI equals the UI of a fresh start in the final locale.

## Open questions
- Catalog syntax: adopt an existing message format (candidates: Unicode MessageFormat 2, Mozilla Fluent) or a Lawh
  syntax built on one; decided in the plan after research (`tmp/l10n/research.out`) and Neon critique.
- Exchange format for R13 (XLIFF 2, or the chosen format's own tooling).
- Locale-aware sorting and case mapping (needed by the file browser's list): this spec or its own.
- Where each OS exposes the language preference list (macOS first).
