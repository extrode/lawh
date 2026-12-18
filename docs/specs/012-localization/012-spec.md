# 012 — Localization
Status: approved (owner, 2026-12-12)
Created: 2026-12-12

Inputs:
- Owner requirement 2026-12-12: "built-in localization so any program built on Lawh can support localization …
  don't hard-code any string … one dictionary for English (en) overwritten by en-US or en-GB … setting the
  localization itself should be a joy and easy … get it right from the beginning." Recorded in `work/todo.md`.
- Prior-art research `tmp/l10n/research.out`.
- Neon critiques `tmp/l10n/012-spec-neon-think1.out` and `-neon-think2.out` (revision 2 takes their agreed points).

## Problem
Lawh has no way to show text in more than one language. Kit controls and apps put their user-visible text in code,
so translating an app means editing code, and the kit's own words (menu items like Paste, accessibility
descriptions, dialog buttons) cannot be translated at all. Every app built on Lawh would re-solve plurals, number
and date formats and regional variants, and most would get them wrong. Retrofitting this later means touching every
control and every app, so it has to exist before the remaining controls are written.

## Goals
- Every user-visible word in the kit and in apps built on Lawh comes from a translatable catalog. Text that must not
  be translated (user data, brand names, symbols) is marked as such, explicitly, never by accident.
- A regional variant (en-GB, en-US, pt-BR, es-MX) holds only what differs; everything else falls back to its parent,
  for every language.
- Translators handle plurals, gender, word order and inline emphasis or links in the catalog, with no code change.
- Adding a string, adding a language and translating are pleasant: plain text, readable diffs, mistakes caught at
  build time with file and line.
- An app switches language while running, and a translator sees catalog edits in a running app at once.
- Missing, untranslated or clipped text is found by tests, not by users.

## Non-goals
- Machine translation, and integration with a translation management service.
- Translating content an app loads at run time (documents, web data); this spec covers the app's own interface text.
- Fonts and shaping per script (spec 002 and the platform shaper cover them).
- Locale-aware sorting and case mapping: a sibling spec, which uses this spec's locale identity and Unicode data.

## User stories
- As an app developer, I write `Save` once as a message, use it by name, and the build tells me if I misspell the
  name or pass the wrong arguments. Passing a plain string where interface text belongs does not compile unless I
  mark it as not-for-translation.
- As a translator for British English, I write only the messages that differ (colour, organise).
- As a translator for Arabic, I give all six plural forms of "N files" without asking a developer for anything.
- As a translator, I see a note and the context of each short or ambiguous message ("Open", verb or adjective?).
- As a library author, my library ships its own messages; an app can reword any of them without forking it.
- As a user, I pick a language in the OS (or in the app) and every label, menu, tooltip, dialog and accessibility
  description follows, laid out right-to-left where the language is; dates and numbers follow my region settings even
  when my interface language differs.
- As a tester, I run the UI suite in a pseudo-language and every untranslated or clipped label fails a test.

## Requirements
- R1 **No accidental literal.** Every text the kit or an app shows to a person or announces to assistive technology
  is either a catalog message looked up by name, or explicitly marked verbatim (user data, a file name, a brand name,
  a symbol such as ⌘S). Interface-text parameters of kit controls accept only those two; a plain string does not
  compile there. Developer diagnostics (logs, assertion text, debug overlays) are not interface text and stay out of
  catalogs. The kit's own interface text ships in the kit's catalog.
- R2 **Two locale axes.** The **message locale** (which language's catalog) and the **format locale** (region:
  number, currency, date, time, 12/24-hour, first day of week, measurement system, calendar) are separate. Both
  default to the user's OS settings and each can be overridden by the app. Locales are named by BCP 47 language tags,
  normalized (case, likely subtags) before use.
- R3 **Fallback.** A locale's catalog may hold any subset of messages. For each entry of the user's ordered language
  preferences, lookup walks from the most specific locale through its CLDR parents (`parentLocales`, then truncation)
  to the base language, then tries the next preference, then the package's source language. A script variant never
  falls back to a different script (Traditional Chinese never shows Simplified).
- R4 **Grammar in the message.** A message takes named arguments and selects its wording on them: plural category
  (cardinal and ordinal, CLDR rules for every language), gender or any app-defined choice, nested where a language
  needs it. Numbers, currencies, dates, times, durations, lists and relative times inside a message are formatted per
  the format locale. A message can mark spans (emphasis, a link, a keyboard key) by name, and the control renders
  them; no raw markup language is written in catalogs.
- R5 **Pleasant authoring.** A catalog is a plain-text file per locale per package, readable by a non-programmer, one
  entry per message: a single line for a simple message, a readable indented block when it has branches. Entries
  carry translator notes and context. Adding a message is one entry in the source catalog and one use in code. Code
  generated from the source catalog is committed and regenerated on save, with a freshness check, until Bayān has a
  build-time step (owner decision 2026-12-12); nobody edits it by hand. The format is an existing standard (or a strict subset of one) rather than a new
  invention, so editors and translation tools already understand it.
- R6 **Build-time checks.** Hard errors: an unknown message name, wrong argument names or incompatible argument types
  at a use site, a catalog syntax error (file and line), an app override whose arguments do not match the
  library message, a translation or regional entry whose message the source catalog does not define (almost always a
  typo: overlays refine the source, never extend it), and two catalog files whose locale names normalize to the same
  tag (`pt-br` and `pt_BR`). Reports (not errors): messages missing per locale, a translation that uses an argument its source
  message does not declare, and app-catalog entries no code uses. A translation may use fewer arguments than its
  source (a language that does not need the count, for instance).
- R7 **Live change.** Switching locale while the app runs loads the new catalogs without blocking the UI (spec 013),
  then swaps them at once; every visible text, accessibility name and layout direction updates with no restart, focus
  stays on the same control, and the change is announced to assistive technology. Lookup and formatting while laying
  out and drawing never touch files. In development, saving a catalog file updates the running app (with the
  run-time styling reload of spec 011 T3p); a file with an error keeps the last good catalog and shows a development
  diagnostic naming file and line.
- R8 **Packages.** The kit and every library carry their own catalogs under their own namespace; names never collide.
  An app can override any library message, per locale, inside the fallback chain (an `en-GB` override does not hide
  the library's `en`).
- R9 **Direction and mixed text.** A right-to-left message locale flips layout direction with no app code: layout
  uses start and end, never left and right (law L013); horizontal keyboard navigation mirrors; each icon declares
  whether it mirrors (back and forward arrows mirror, media and brand icons do not); any control can override its
  direction (ltr, rtl, auto). Arguments inside a message are bidi-isolated so mixed-direction text displays in the
  right order.
- R10 **Pseudo-locales.** Lawh ships an accent pseudo-locale (accented, bracketed, lengthened more for short text than
  long: about +100% under 10 characters, +35% medium, +20% long) and a right-to-left pseudo-locale. The UI test
  framework runs any suite under them and reports interface text that was not transformed (an unmarked literal) and
  text clipped or overflowing its control. Verbatim text is exempt.
- R11 **Never blank, never a crash.** A message missing from every locale in the chain shows its name marked as
  missing in development builds and the source-language text in release builds. A missing or corrupt catalog file at
  run time falls back the same way and is reported once.
- R12 **Cost.** Message lookup cost does not grow with catalog size; catalogs outside the chain are not loaded;
  formatting allocates nothing for a message without arguments. Startup time, frame time and binary size (Unicode
  locale data included) are measured before and after and reported against budgets set by measuring first.
- R13 **Exchange.** Catalogs export to and import from a standard format translation tools read. A round-trip test
  (export, edit, import, build) keeps translator notes, developer comments, placeholders and plural or selector
  branches.
- R14 **OS integration.** The app declares its supported languages to the OS (on macOS, the bundle's localizations),
  so OS-drawn parts (standard menus, open and save panels, permission prompts) match the app's language.

## Acceptance criteria
- R1: given the kit's control gallery under the accent pseudo-locale, when every control is shown and every menu
  opened, then every visible and announced text is transformed or marked verbatim; passing a plain string as a button
  label fails the build.
- R2: given message locale `en` and format locale `de-DE`, then "{count} files" with 1234 shows "1.234 files".
- R3: CLDR's parent data gives en-GB → en-001 → en and en-AU → en-001 → en (`parentLocales.json`, checked
  2026-12-12). Given catalogs `en` ("color") and `en-001` ("colour") and a user preference `en-AU`, then the message
  shows "colour"; with `en-GB` holding "colour" and no `en-001`, an `en-AU` user sees "color". Given `zh-Hant-HK`, a
  message present only in `zh-Hans` is not used.
- R4: given "{count} files" with all Arabic plural forms, then 0, 1, 2, 3, 11 and 100 each pick the CLDR form; given a
  message with a link span, the control shows the link and activates it.
- R6: given code using a message name absent from the source catalog, then the build fails naming the name, file and
  line; given a Russian translation that omits `{count}`, the build passes.
- R7: given a running app, when the locale changes from en to ar, then all text, accessibility names and the layout
  direction change, focus stays on the same control, and no frame misses its budget during the switch.
- R10: given a label with a fixed width, under the accent pseudo-locale its overflow is reported by the UI test.
- R11: given a name missing everywhere, then a development build shows it marked and a release build shows the source
  text; given a truncated catalog file, the app starts and reports it once.
- R13: round-trip of a catalog with notes and a six-branch plural message is lossless.

## Law candidates
- L-a For every text the kit shows or announces, the text came from a catalog lookup or is marked verbatim (proved
  under the pseudo-locale: no untransformed, unmarked string in any frame or accessibility tree of the UI suite).
- L-b For every locale chain and every message name in the source catalog, lookup returns a non-empty string.
- L-c For every locale catalog, every argument a translation uses is declared by its source message with a compatible
  type.
- L-d After any sequence of locale changes, the visible UI equals the UI of a fresh start in the final locale.

## Open questions
- Catalog format: Unicode MessageFormat 2 (CLDR stable since CLDR 47, March 2025; implementations still maturing)
  or Mozilla Fluent (syntax 1.0, 2019; readable multi-line blocks, terms). Decided in the plan.
- Source of Unicode locale data (plural rules, formats, parents): bundled CLDR data, OS formatting services, or a mix;
  decided in the plan against the R12 size and startup budgets.
- Exchange format for R13 (XLIFF 2, or the chosen format's own tooling).
- Where each OS exposes the language and region preferences (macOS first).
