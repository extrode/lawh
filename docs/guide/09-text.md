# 9. Text for people

Everything the kit shows or says is a `Text`, not a `string`, so that you decide each time which of two things it is:

- **Your words**: “Add”, “3 books”. They belong in a catalog, where they can be translated.
- **Someone's data**: a title they typed, a file's name. `Text.verbatim(…)`: shown as it is, never translated.

The chapters before this one used `Text.verbatim` for both, to have less to explain. In an app you ship, only the second
kind has it.

## The catalog

`src/words/en.ftl` holds the source words. The format is [Fluent](https://projectfluent.org):

<!-- quote: samples/09-text/src/words/en.ftl -->
```ftl
# Button that adds the typed book. Up to 12 characters.
add = Add

# How many books are in the list, under the field.
# @arg count: number
book-count = { $count ->
    [one] { $count } book
   *[other] { $count } books
}

# The book added last. $title is what the user typed.
last-added = Added “{ $title }”
```

The comment is for the translator, who sees neither your window nor your code. Say where the words stand and how long
they may be.

Never build a sentence from pieces in code. English has two forms of “book”; Arabic has six, and the catalog is where
they go:

<!-- quote: samples/09-text/src/words/ar.ftl -->
```ftl
book-count = { $count ->
    [zero] لا كتب
    [one] كتاب واحد
    [two] كتابان
    [few] { $count } كتب
    [many] { $count } كتابًا
   *[other] { $count } كتاب
}
```

A tool turns the catalogs into a Bayān file. Run it after each change, in your project's folder:

```console
$ bayan run ../lawh/tools/l10n/compile.byn -- --source src/words/en.ftl --overlay src/words/ar.ftl \
    --out src/words/l10n-gen.byn --space reading
$ sed -i '' 's/^import kit/import lawh.kit/' src/words/l10n-gen.byn
```

It reports each message a translation lacks; the English one shows in its place. `--space` names your app's messages,
and with it the translations are compiled into the program, so there is no file to ship or to lose. The second line is
needed for now, as for the style sheet in chapter 4. A message's name becomes a function's name, so Bayān may warn about
a word it doesn't know, such as `arabic`: add it to `grammar` in `package.byn` (chapter 2).

## Using it

Each message is a function of `Msg`, in the module `words`. A wrong name or a missing value doesn't compile:

<!-- quote: samples/09-text/src/reading/reading.byn -->
```bayan
r.title = v.field(Msg.titleField(), for: .typed, submit: .add)
let _ = v.button(Msg.add(), for: .add)
```

<!-- quote: samples/09-text/src/reading/reading.byn -->
```bayan
void refresh(ref this, ref Controls c) uses alloc {
    c.setText(count, to: Msg.bookCount(books.length))
    c.setText(last, to: Msg.lastAdded(books[books.length - 1])) if books.length > 0
}
```

Give the window the catalogs, and the languages the user chose in the system's settings, before the first control:

<!-- quote: samples/09-text/src/reading/reading.byn -->
```bayan
/// The kit's own words, then the app's, in every language they have.
Catalogs catalogs() uses alloc {
    var all = Ui.sourceCatalogs()
    all.add(Msg.sourceCatalog())
    Msg.addOverlays(to: ref all)
    return all
}
```

<!-- quote: samples/09-text/src/reading/reading.byn -->
```bayan
var ui = Ui.makeDefault(by: GlyphSource.synthetic())
// The languages the user chose in the system's settings, best first.
let first = ui.changeLocale(ref p, to: "en", for: ["en", "ar"])
ui.setCatalogs(catalogs())
ui.setLocale(first.locale())
```

To switch while the app runs:

<!-- quote: samples/09-text/src/reading/reading.byn -->
```bayan
case .language(let tag):
    let plan = c.ui.chooseLocale(ref p, as: [tag], to: "en", for: ["en", "ar"])
    let _ = c.ui.applyLocale(catalogs(), for: plan, to: ref p)
```

Every text in the window changes at once, those the kit made too. You set none of them again: a control remembers its
message, not the words. That is the other reason for `Text`.

<!-- run: 09-text -->
```console
$ bayan run -- --fake-host "tab,text:41,text:0a,click:160x114"
كتاب واحد
```

## Right to left

In Arabic the whole window mirrors: rows run from the right, and scroll bars and splits change sides. You get this for
nothing if you

- use `inline-start` and `inline-end` in CSS, never left and right (chapter 4);
- don't place things by hand;
- don't put arrows in words (“Next →”).

A title typed in Arabic runs from right to left in an English window as well. The kit sees to that for each text by
itself, and it fences off a value inside a message, so that an Arabic title can't turn the English around it. The fence
is two invisible characters round the value, which matters in tests: the label's words are not exactly `1 book`. Find
such a label by its message (chapter 10).

## Trying it without a translation

Two made-up languages show what you forgot. `chooseLocale` with `en-XA` gives English that is longer and has accents,
and anything without accents is a text that isn't in the catalog. `ar-XB` gives English from right to left.

Next: [Testing without a screen](10-testing.md)
