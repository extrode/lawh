# 12. Compiler errors

The errors you are likely to meet in a Lawh app, with the wrong line and the right one. All come from programs that were
tried: [samples/12-errors/wrong](samples/12-errors/wrong/src/reading/mistakes.byn) has each mistake and
[samples/12-errors/right](samples/12-errors/right/src/reading/right.byn) the same functions put right.

Two habits first:

- The compiler prints Lawh's own warnings before your errors. Start at the bottom, or look for lines that begin with
  `error`: `bayan check 2>&1 | grep -A 6 '^error'`.
- Every error has a code. `bayan explain BYN2104` says more about it.

| Code | It says | See |
|---|---|---|
| BYN2001 | `uiFrame` is not defined | [Functions of a module](#functions-of-a-module) |
| BYN2004 | no module `kit.ui.layout` | [Generated files](#generated-files) |
| BYN2007 | `a` is already a local here | [Names in use](#names-in-use) |
| BYN2104 | `title` is immutable | [`let` and `var`](#let-and-var) |
| BYN2202 | expected `Text`, found `string` | [Words are `Text`](#words-are-text) |
| BYN2202 | expected `string`, found `string?` | [The field may be gone](#the-field-may-be-gone) |
| BYN2202 | expected `dyn ref IControl`, found `Label` | [Not every control does everything](#not-every-control-does-everything) |
| BYN2208 | `+` cannot be applied to `string` and `i64` | [Strings](#strings) |
| BYN2239 | no unit has the symbol `pt` | [Sizes](#sizes) |
| BYN2301 | missing argument `for` for `beginDialog` | [A dialog needs its Esc](#a-dialog-needs-its-esc) |
| BYN2306 | argument for `v` must be passed as `ref` | [`ref` at the call](#ref-at-the-call) |
| BYN2410 | `switch` does not handle every `Act` | [A new action](#a-new-action) |
| BYN2864 | `local/lawh` declares `.fs`, which your app does not | [Capabilities](#capabilities) |
| BYN3005 | `p` is passed by `ref` and again in the same call | [Lending twice](#lending-twice) |
| BYN3201 | the value of this `v.button(…)` is unused | [Unused handles](#unused-handles) |
| BYN3203 | `24` has no unit | [Sizes](#sizes) |
| BYN3222 | `run` names both a function in this module and the imported module | [Names in use](#names-in-use) |
| BYN3223 | the lambda captures, so `loader` cannot store it | [Values in a job's result](#values-in-a-jobs-result) |
| BYN5004 | 2 unlabeled parameters | [Labels](#labels) |

## `let` and `var`

BYN2104. A call that changes a control borrows its handle, and only a `var` can be borrowed so, though the handle itself
doesn't change.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
let title = v.label(Text.verbatim("Books"))
v.controls.setText(title, to: Text.verbatim("My books")) // BYN2104
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
var title = v.label(Text.verbatim("Books"))
v.controls.setText(title, to: Text.verbatim("My books"))
```

A handle in a field of your struct, used in a method with `ref this`, never has this trouble.

## Words are `Text`

BYN2202. A `string` doesn't become a `Text` by itself. Use a catalog message, or `Text.verbatim` for data (chapter 9).

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
let _ = v.button("Add", for: .add) // BYN2202
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
let _ = v.button(Text.verbatim("Add"), for: .add)
```

## Unused handles

BYN3201. Every call that makes a control returns its handle. Say so when you don't need it: `let _ =`.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
v.button(Text.verbatim("Add"), for: .add) // BYN3201
```

## Sizes

BYN3203. A size has a unit. The compiler suggests `24ptu`, which is not what you want: that is 24/64 of a point. Write
`24pt`.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
let _ = v.rows(Text.verbatim("Results"), by: 24, for: .add) // BYN3203
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
let _ = v.rows(Text.verbatim("Results"), by: 24pt, for: .add)
```

BYN2239, “no unit has the symbol `pt`”, means that this file lacks an import:

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
import lawh.kit.ui.units
```

## A dialog needs its Esc

BYN2301. `beginDialog` must be told which action Esc gives.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
let dialog = v.beginDialog(Text.verbatim("Edit")) // BYN2301
```

The same error comes for an action that lacks a value: `.rename(1)` when the case is `rename(i64 id, string to)`.

## Not every control does everything

BYN2202. A label can't be disabled, so `setEnabled` doesn't take one. `IControl` is what takes the focus: a button, a
checkbox, a field, a list, a table, a canvas. Give a label a class instead.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
v.controls.setEnabled(title, to: false) // BYN2202
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
v.controls.setClass(title, as: "secondary", to: true)
```

## The field may be gone

BYN2202, with `string?`. What you read from a handle may be null, as the control may have been removed.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
return v.controls.text(field) // BYN2202
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
return v.controls.text(field) ?? ""
```

## A new action

BYN2410. You added a case to the union, and this `switch` doesn't know it. The message lists what is missing. Add the
cases; `default: {}` also silences it, but then the compiler can't tell you the next time.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
switch a { // BYN2410
    case .add: {}
}
```

## Lending twice

BYN3005. The call changes one part of `p` and is given another part of it. Copy the handle to a local first: a copy
stands for the same control.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
p.isBusy.show(ref v.controls, for: p.title, by: (ref c, ref s, on) => c.setShown(s, to: !on)) // BYN3005
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
var title = v.label(Text.verbatim("Books"))
p.title = title
p.isBusy.show(ref v.controls, for: title, by: (ref c, ref s, on) => c.setShown(s, to: !on))
```

## Strings

BYN2208. Strings aren't added. Write the value into the string.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
let _ = v.label(Text.verbatim("Books: " + count)) // BYN2208
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
let _ = v.label(Text.verbatim($"Books: {count}"))
```

## Functions of a module

BYN2001. An import lets you use a module's *types* by their own names (`Ui`, `Text`), but its *functions* with the
module's name before them.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
uiFrame(ref v.controls.ui, to: ref p, through: ref rows) // BYN2001
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
control.uiFrame(ref v.controls.ui, to: ref p, through: ref rows)
```

When you give the module another name with `as`, its types need that name too: `background.UiLoop`.

## `ref` at the call

BYN2306. What a function may change is marked where it is called.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
refresh(v) // BYN2306
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
refresh(ref v)
```

## Labels

BYN5004, and BYN5006 with it. A function has one parameter without a label. The others take one of `from to until
through at by for as with into`, each once.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
void twoPlainParameters(ref View<Act> v, i64 count) uses alloc {} // BYN5004
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
void twoPlainParameters(ref View<Act> v, for i64 count) uses alloc {}
```

## Names in use

BYN2007. A local can't have the name of another one in reach. It happens most in `act`, whose parameter is `a`:

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
titles.sort(by: (a, b) => a < b) // BYN2007
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
titles.sort(by: (x, y) => x < y)
```

BYN3222. Your function `run` and Lawh's module `run` can't share a name. Rename the import:

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
import lawh.kit.ui.run as background
```

## Values in a job's result

BYN3223. The function that turns a job's result into an action is kept until the job ends, so it can't use locals of the
function it is written in. Ignore the advice about `move` and `dyn`: `Jobs` takes no such function. Send the value along
with the work and get it back with the result.

<!-- quote: samples/12-errors/wrong/src/reading/mistakes.byn -->
```bayan
let _ = loader.start("path", by: words => .rename(id, words)) // BYN3223
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
/// What a load gives: whose it is, and the words.
struct Found {
    i64    id
    string words
}
```

<!-- quote: samples/12-errors/right/src/reading/right.byn -->
```bayan
let _ = loader.start(id, by: found => .rename(found.id, found.words))
```

The `wrap` function of a part (chapter 6) isn't kept, so it may use locals.

## Generated files

BYN2004, “no module `kit.ui.layout`” or “no module `kit.locale`”. You ran the style or the message compiler and not the
`sed` line after it (chapters 4 and 9). In your project Lawh's modules start with `lawh`.

## Capabilities

BYN2864. Lawh reads files, so your `package.byn` has to allow it: `capabilities: [.fs]`.

## It compiles and is still wrong

What the compiler can't see:

| You see | Look for |
|---|---|
| “`button: no command "add"`” as it starts | The command is added after its button |
| “`end: this is box 3, but the innermost open one is box 5`” | `end` in the wrong order |
| “`Keyed.end: the last new row has no controls; call add`” | `place` was true and `add` wasn't called |
| A list shows old rows | `rowsChanged` (chapter 5) |
| A table shows old cells | `gridReset` (chapter 5) |
| A list or table stays empty | `ui.frame` where `control.uiFrame` is needed |
| A menu stays open | Its action doesn't `close` it (chapter 6) |
| A style does nothing | A misspelled class, or the compiled sheet is old |
| The keyboard does nothing | The focus is on a disabled button (chapter 3) |

[Back to the contents](README.md)
