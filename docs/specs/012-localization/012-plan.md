# 012 — Plan
Spec: ./012-spec.md

## Approach

**Catalogs are Fluent files; messages are typed values; text is resolved late.** Each package keeps
`locales/<tag>.ftl` (Fluent syntax 1.0, a strict subset: messages, attributes, terms, comments, select expressions,
placeables; no functions beyond `NUMBER`/`DATETIME` and our span names). A Bayān tool, `tools/l10n/compile.byn`,
reads a package's source catalog (`en.ftl`) and writes `l10n-gen.byn`: one typed constructor per message
(`Msg.filesCount(count: i64) -> Text`), so a misspelled name or a wrong argument is a compile error (R1, R6). The
other locales are checked by the same tool (R6 errors and reports) and shipped as data files read at run time, so a
catalog outside the preference chain is never loaded (R12).

Controls stop taking `string` for interface text and take `Text`: either a message (id plus arguments) or
`Text.verbatim(s)`. The node table stores the `Text`, not the resolved string. A frame step resolves texts against
the active `Locale` (message chain + format locale) before layout, so a locale swap is "replace the active catalogs,
mark every text node dirty" (R7, law L-d), never a rebuild of the UI.

**Why Fluent over MessageFormat 2.** Both meet R4. Fluent has a stable file format with multi-line blocks, comments
and terms, which is what R5 asks of authoring; MF2 standardizes the message syntax but its resource (file) format is
not final, and its `.match` blocks read worse to a non-programmer. Fluent's select-on-plural maps to CLDR categories
exactly like MF2's. If MF2's resource format settles, an MF2 export is an R13 exchange target, not a rewrite.

**Why generated, committed accessors.** Bayān has no build-time hook (`bayan help build`: no generate step, no file
embedding), so a compile-time check of message names needs generated Bayān code. The repo already does this for the
style property table (`src/kit/ui/style/properties-gen.byn`), the look (`look-gen.byn`) and the Unicode tables, each
with a freshness script. R5 was amended for this (owner decision 2026-12-12). The
pleasant path stays one edit: `lawh-l10n watch` regenerates on save, and the freshness check fails a stale file.

**Locale data: bundled where results must be identical everywhere, OS where it is large.** Bundled and generated
from vendored CLDR JSON (as `scripts/fetch-unicode.sh` vendors UCD): plural rules (cardinal + ordinal), `parentLocales`,
`likelySubtags`, and per-language character direction. These are small, drive fallback and grammar, and must be
deterministic in `bayan test` on every OS. Number, currency, date, time, list and relative-time formatting go through
a `Formats` interface on `Platform`: macOS implements it with CoreFoundation formatters (CFNumberFormatter,
CFDateFormatter) over FFI; `Platform.fake` implements a small, exact table for `en`, `de-DE`, `ar` used in tests.
Binary cost of OS formatting is zero; the bundled tables are measured against R12 budgets.

**D-F1 macOS formats (2026-12-27, asked by Midad).** An app calls `Platform.userFormats()` and gets an `IFormats`, or null
where there is no native host; `formats()`, the fake's table, stays as it was.
- The tag gives the language; the user's settings give the region, calendar, digits and clock. In the user's own language
  the locale is `AppleLocale` as it stands, so a text reads as in the system's apps. In another it is the tag in the user's
  region: `de` for `ar_SA` is `de_SA`, `en-GB` is `en_GB@rg=sazzzz`. So a region in the tag never overrides the user's.
- Dates are in the user's calendar: Umm al-Qura by default in Saudi Arabia, as macOS has it, unlike CLDR 49 and the fake
  (Gregorian). The `CalendarDate` passed in is Gregorian always.
- "24-hour time" and "12-hour time" in System Settings (`AppleICUForce24HourTime`, `…12HourTime`) win over the region's clock.
- Dates and times: CFDateFormatter with the `yMd`, `yMMMMd` and `jm` skeletons, in GMT, since the caller passes a day or a
  wall clock and not a moment. Numbers: CFNumberFormatter, decimal text by way of NSDecimalNumber, not a double. Relative
  times: NSRelativeDateTimeFormatter. Lists: ICU's `ulistfmt` (`libicucore`), as NSListFormatter has no "or".
- Formatters are kept per tag (64 at most, then made again) and shared by all a host gives. Each call reads the settings again
  (cached by CFPreferences) and drops the formatters only when one changed. Closing the host releases them.

## Tech / dependencies

- Bayān v0.5.2 (pinned; the 0.5.3 pin is separate work). No third-party libraries.
- CLDR JSON (`cldr-json` release, `cldr-core` package: `supplemental/plurals.json`, `ordinals.json`,
  `parentLocales.json`, `likelySubtags.json`, `characterOrder` from `cldr-misc-full`). Version chosen at fetch time
  and recorded in `testdata/cldr/<version>/SHA256SUMS`. **Fetching it is a download and needs the owner's OK** (file,
  source, size) in the task that does it.
- Fluent syntax 1.0 (projectfluent.org spec, 2019); our parser implements the subset above, written in Bayān.
- macOS: CFLocaleCopyPreferredLanguages, CFLocaleCopyCurrent and the CF formatter APIs via `extern c` in
  `src/kit/platform/macos/`. Exact signatures are checked against the SDK headers in the task, not assumed here.
- Exchange: XLIFF 2.0 (OASIS) export/import.

## Changes by area

- `tools/l10n/fluent.byn` (new) — Fluent subset parser with file/line diagnostics (R5, R6).
- `tools/l10n/compile.byn` (new) — reads `locales/*.ftl` of a package, writes `l10n-gen.byn` (typed constructors,
  argument types inferred from use: a placeable inside a plural selector or `NUMBER()` is numeric, else text; an
  explicit `# @arg count: number` comment overrides). Emits R6 errors (unknown/extra message in an overlay, argument
  mismatch with the library message, tag collision after normalization, syntax) and reports (missing per locale,
  undeclared argument in a translation, unused app entries). Unused detection scans `.byn` sources for
  `Msg.<name>` uses (R6).
- `tools/l10n/watch.byn` + `scripts/l10n-check.sh` (new) — regenerate on save; freshness and R6 check for CI, in
  the shape of `scripts/check-unicode-tables.sh` (R5, R6).
- `scripts/fetch-cldr.sh`, `tools/l10n/gen-cldr.byn` (new) → `src/kit/locale/cldr-gen.byn`: plural rules compiled to
  Bayān predicates, parent and likely-subtag tables (R2, R3, R4, R12).
- `src/kit/locale/` (new module `kit.locale`):
  - `tag.byn` — BCP 47 parse, case normalization, likely-subtags maximize/minimize (R2).
  - `chain.byn` — fallback chain per preference entry: CLDR parent, then truncation, never across scripts; then next
    preference; then source language (R3, law L-b).
  - `plural.byn` — category for a number per locale (R4).
  - `catalog.byn` — run-time Fluent catalog: parse once into an id-indexed table (constant-time lookup, R12),
    resolve select expressions, bidi-isolate arguments with FSI/PDI (R9), named spans as runs for the control (R4).
  - `text.byn` — the `Text` type (message | verbatim), `Locale` (message chain + format locale + direction),
    resolution (R1, R11).
  - `pseudo.byn` — accent and right-to-left pseudo-locales, applied after resolution, skipping arguments and
    verbatim text; lengthening per R10's bands (R10).
  - `formats.byn` — `Formats` interface and the fake table (R2, R4).
- `src/kit/ui/control/ui.byn`, `status.byn`, `command.byn`, every builder taking `string text|name|title` — change
  to `Text` (R1). Kit words (`"Status"` at `status.byn:11`, edit-menu titles, accessibility names) move to
  `src/kit/locales/en.ftl` (R1).
- `src/kit/ui/node/` — store `Text` per text node; a resolve step before layout; `Table.relocalize()` marks all text
  nodes and the direction root dirty (R7, R9, L-d).
- `src/kit/ui/layout/` — direction from `Locale` at the root; per-node `direction: ltr|rtl|auto` override (R9).
  Start/end already hold (law L013).
- `src/kit/ui/control/icon.byn` — `mirrors` flag per icon, honoured in rtl (R9). Keyboard navigation mirrors
  left/right in rtl in `focus.byn` and list/scroll handlers (R9).
- `src/kit/platform/macos/` — read OS language and region preferences; observe changes
  (`NSCurrentLocaleDidChangeNotification`) and post a locale-changed event; CF formatters behind `Formats` (R2, R7).
- `src/kit/ui/testkit/` — `UiTest` runs under a pseudo-locale; reports untransformed unmarked text in frames and the
  accessibility tree, and text overflowing its node box (R10, law L-a).
- Live change: catalog load for a new locale runs as a spec 013 task (fiber, file I/O off the frame), then swaps on
  the UI thread in one step; the platform announces the change to assistive technology; focus keeps its node id
  (R7). Hot reload in development rides spec 011 T3p's file watch; a parse error keeps the last good catalog and
  shows a development diagnostic (R7, R11).
- Packages: each package's generated `Msg` lives in its own namespace (`kit.Msg`, `app.Msg`); app overrides are
  `locales/<tag>.ftl` entries named `kit.<id>` that the chain consults before the library's catalog at the same
  locale level (R8).
- `tools/l10n/xliff.byn` (new) — export/import XLIFF 2.0 keeping notes, comments, placeholders and select branches
  (as Fluent source inside `<source>`/`<target>` with placeholders as `<ph>`); round-trip test (R13).
- Bundling (R14) — the app bundler writes `CFBundleLocalizations` from the package's catalog tags. Lawh has no app
  bundler yet (no `Info.plist` anywhere in the repo); see Risks.
- Docs: `docs/architecture/<next>-localization.md` (how to add a message, a language, a regional overlay; pseudo
  runs), constitution Testing line: interface text is `Text`, never `string`.

## Data / interfaces

```
// catalog source, src/kit/locales/en.ftl
## Edit menu
# Verb: put the clipboard contents at the caret.
edit-paste = Paste
files-count = { $count ->
    [one] { $count } file
   *[other] { $count } files
}
link-help = Read the <link>help page</link>.     # span name `link` rendered by the control
```

```
// generated, src/kit/l10n-gen.byn (do not edit)
public struct Msg {
    public static Text editPaste()
    public static Text filesCount(i64 count)
}
```

```
public struct Text      // kit.locale
    static Text verbatim(string s)
    // message form built only by generated constructors
public struct Locale
    List<Tag> messageChain; Tag format; Direction direction
ui.button(Msg.editPaste(), to: row)            // compiles
ui.button("Paste", to: row)                    // does not: string is not Text
ui.label(Text.verbatim(file.name), to: row)   // user data, exempt from catalogs and pseudo checks
```

Run-time files: `locales/<tag>.ftl` shipped beside the executable (bundle `Resources/locales/` on macOS); the
source locale is also compiled in as constant data so R11's release fallback never touches a file.

## Risks & mitigations

- **Generated files (R5, approved 2026-12-12).** Watch mode + freshness check; a board ask to Bayān for a build-time
  generate step, after which the files stop being committed.
- **Untrusted input:** catalogs come from translators. The parser bounds nesting depth and file size, never
  evaluates code, and a placeable can only name declared arguments; XLIFF import rejects entities/DTDs.
- **Bidi spoofing:** translations containing bidi control characters are reported by the compiler (R9).
- **CLDR download** needs the owner's OK; until then tests use a hand-written fixture of the few locales the
  acceptance criteria name.
- **OS formatters differ by macOS version:** tests assert through `Platform.fake`; the macOS formatter gets a
  smoke test only (format contains the expected grouping symbol), not exact strings.
- **Function values:** Bayān 0.4/0.5 limits on function values in tables (BYN2822 in spec 005) mean plural rules are
  generated as a `switch` per language, not a table of closures.
- **R14 has no bundler to attach to.** The task writes the localization list a bundler consumes and a test of it;
  attaching it to a real bundle waits for the bundling work (todo line added if none exists).
- **Migration size:** every `string text` parameter in controls changes. Done in one task per control file, with
  demos and tests updated in the same task, so the tree builds after each.

## Coverage check

| R | Covered by |
|---|---|
| R1 | `Text` type, builder signatures, kit `en.ftl`, pseudo-locale untransformed check |
| R2 | `tag.byn`, `Locale` two axes, macOS preference read, `Formats` |
| R3 | `chain.byn`, `parentLocales`/`likelySubtags` tables |
| R4 | Fluent select + `plural.byn`, `Formats`, named spans |
| R5 | Fluent subset, translator comments; generated accessors (approved) |
| R6 | `compile.byn` errors and reports, `l10n-check.sh` |
| R7 | late resolution, `relocalize`, 013 task load, T3p hot reload |
| R8 | per-package namespace, `kit.<id>` overrides in chain |
| R9 | root direction, per-node override, icon `mirrors`, mirrored nav, FSI/PDI isolation |
| R10 | `pseudo.byn`, `UiTest` pseudo runs, overflow report |
| R11 | dev marker, compiled-in source locale, corrupt file fallback reported once |
| R12 | id-indexed lookup, lazy per-chain load, no-arg no-alloc path, size/startup/frame measurement via `tools/budget` |
| R13 | `xliff.byn` + round-trip test |
| R14 | localization list for the bundler; attachment blocked on bundling (Risks) |

Laws L-a (pseudo UiTest), L-b (chain property test over all source ids × generated chains), L-c (compiler property
test over catalogs), L-d (invariant: random locale switches vs fresh start) map to the testkit, `chain.byn`,
`compile.byn` and `relocalize`.
