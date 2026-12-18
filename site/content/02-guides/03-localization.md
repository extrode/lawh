# Localization

Every word a Lawh app shows comes from a message catalog or is marked as user data. That one rule is what lets a window switch language while it runs, and lets a test prove no English string slipped through.

## Two kinds of text

A control takes a `Text`, never a `string`:

- **A catalog message**, `Msg.saveButton()`, for anything you wrote: labels, buttons, titles, announcements.
- **`Text.verbatim(s)`** for anything you did not write: a file name, what the user typed, an identifier.

Lawh's tests fail any shown or announced text that is neither, so a plain string cannot sneak in.

## Write the catalog

Catalogs are [Fluent](https://projectfluent.org/) files, one per language. The source language, usually English, is `en.ftl`:

```text
## Toolbar

# Button that saves the open document. Up to 16 characters.
save-button = Save

# Status bar text after a save; $name is the file name.
saved-file = Saved { $name }

# Row of the results list; $number counts from 1.
result-row = Result { NUMBER($number) }

# Status bar count of selected files.
selected-count = { $count ->
    [one] One file selected
   *[other] { $count } files selected
}
```

Give each message a comment that says where it appears and how long it may be: the translator has nothing else to go on. Ids are lowercase words joined by `-`.

## Compile it

The message compiler turns the catalog into typed Bayān accessors: `save-button` becomes `Msg.saveButton()`, `saved-file` becomes `Msg.savedFile(name)`. A message with two or more arguments takes a generated struct with no defaults, so a missing argument does not compile. The gallery compiles its own catalogs like this, from the Lawh checkout:

```sh
"$BAYAN" run tools/l10n/compile.byn -- \
    --source src/demos/gallery/locales/en.ftl \
    --overlay src/demos/gallery/locales/ar.ftl \
    --out src/demos/gallery/l10n-gen.byn \
    --localizations src/demos/gallery/localizations.txt
```

`--overlay` adds each translation, and the compiler checks it against the source: no unknown ids, no arguments the source does not declare. `--localizations` writes the list of languages you ship. Add `--check` in CI to fail on a stale generated file. `tools/l10n/watch.byn` recompiles on every save while you work.

## Translations

Copy `en.ftl` to `<tag>.ftl`, where the tag is a BCP 47 language tag such as `ar`, `de` or `zh-Hant`, and translate the messages. Keep the ids. A message left out falls back, with a report, not an error.

The fallback runs along a chain: for `de-AT` it is `de-AT`, then `de`, then your source language. So a regional file such as `de-AT.ftl` holds only the messages that differ from `de.ftl`.

Translators who use CAT tools can work in XLIFF 2.0:

```sh
"$BAYAN" run tools/l10n/xliff.byn -- export locales/en.ftl out/en.xlf
"$BAYAN" run tools/l10n/xliff.byn -- import out/ar.xlf locales/ar.ftl
```

## Load and switch language

The source catalog is compiled into the app. Other languages load at run time, from files you ship beside it:

```swift
var c = Ui.sourceCatalogs()                         // Lawh's own strings
c.add(Msg.sourceCatalog())                          // your English
c.addSource("ar.ftl", as: arabicText, for: "ar", at: "")
ui.setCatalogs(move c)
```

A missing, cut-off or non-UTF-8 file falls back along the chain and is reported once; read the reports with `ui.catalogs.takeReports()`.

To switch language, ask for a plan, load the catalogs it names, then apply them:

```swift
let plan = ui.chooseLocale(ref p, as: ["ar"], to: "en", for: ["en", "ar"])
// … load a Catalogs for plan.tags, ideally off the UI thread …
let _ = ui.applyLocale(move loaded, for: plan, to: ref p)
```

`applyLocale` swaps everything at the start of the next frame: every label, accessible name and command title is resolved again, and the layout mirrors if the direction changed. A load that a newer switch has replaced is dropped. `ui.changeLocale` does the same from the system's preferred languages, for when the user changes them while your app runs. The gallery's [loop](../../../src/demos/gallery/gallery.byn) is a full example with a loader fiber.

Plural categories and number formats come from CLDR, so `{ $count -> … }` picks the right form in Arabic's six plural categories as well as English's two.

## Pseudo-locales

Two fake languages find bugs before a translator does:

- **`en-XA`**, long: every message gains accents and brackets and grows by up to double. Clipped or untranslated text stands out.
- **`ar-XB`**, right to left: English text, laid out right to left. Layout that does not mirror stands out.

Try them in the [gallery](../01-get-started/03-gallery.md) with <kbd>⌘3</kbd> and <kbd>⌘4</kbd>. In a test, `UiPseudoAudit` runs your window under one and lists every text that was not transformed (a plain string got through) and every label that overflows its box:

```swift
import lawh.kit.ui.testkit

var audit = UiPseudoAudit.start(ref ui, as: .accent)   // or .rightToLeft
// after each frame:
audit.after(ref ui, through: ref platform)
assert audit.findings.length == 0
```

## Changing Lawh's own words

Lawh ships its own strings (OK, Cancel, the Edit menu) in English, and in Arabic from 0.2. To reword one without touching Lawh, add `kit-<id>` to your own catalog, for example `kit-dialog-ok = Okay`, and pass Lawh's catalog to your compile step with `--library <lawh>/src/kit/locales/en.ftl --prefix kit`. The compiler then rejects an override of a message that does not exist.
