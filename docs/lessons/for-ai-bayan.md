# Lessons for AI agents: Bayān language

Part of `for-ai.md` (its editing rules apply). Key: →2001 = error BYN2001.

## 1. Bayān 0.5.8 language & compiler (cap 38)

- Reserved, never as name/local/field/enum case/label: `checked out move select fail fails in with context byte long model`.
- Each required param after the object needs a particle label, each once: `from to until through at by for as` (`ref`/`move` too: `through ref`, `to move`); not `in into with of and keep within` (→5004/5006/5008).
- Name every `bool` arg (`restore(back: true)`, →2305); in `extern c` calls also every arg after a named one (→2304). A defaulted param may be labeled by name. Trust the pinned compiler over the spec.
- Discard: `let _ = f()` (`_ = f()` →2001, `x.removeLast()` too). Postfix `if` can't guard a `let`; `x unless a || b` →1022: `if !(a || b)`.
- `case a or b:`, not `case a, b:`; `case .a(let _) or .b` →2022 (two arms). Multi-line `switch =>` expr won't parse: if-chain.
- `let t = voidCall() catch switch {…}` →2025; assigning in a `catch switch` arm →1001: move the call into a helper that `return`s.
- `let (a, b) = f()` →1001, `t.0` won't parse: return named tuples (`(i32 width, i32 height)`, `t.width`). Split a unique tuple: `switch move t { case (let a, let b): … }`.
- Type-first: `i64 k`, not `k: i64` (→1043; calls still `k: x`). Module values need `()`: `Rgba red() => …` (→1012/1005). Struct literals may omit defaulted fields.
- No `public const` (→1001) or struct literal in `const` (→2219): use a fn, or private const w/ value in doc. Constants camelCase (`gcbZwj`).
- No overloads, even by param type; field & method can't share a name (→2006); enum statics →1001: put tables on a namespace struct. No `throw`: return a code or `fails`.
- No generic methods (→2022); public generic free fn →2001 from tests/: test in sibling `src/<module>/x.test.byn`. `where A : struct` →1003.
- Qualify imported free fns (`run.advance`, `control.uiFrame`); bare →2001. API tests/ must see: prefer `public static` on a struct.
- No re-exports: moving types to a new module → add its import to every user, generator-emitted imports too. Import cycle →2010 (`kit.css` imports `kit.ui.style`, never back).
- A field named like an imported module (`text`) shadows it in methods. `style.Compound { … }` won't parse & an aliased import hides that module's bare names: `type StyleCompound = style.Compound`.
- Bare `Task<I, O>` is Bayān's own (→2023); `run.Task<…>.make()` in an expr →1001: reach lawh's via `type` alias.
- Member names spell-checked per word (→5014): add domain words to `grammar` in package.byn.
- `bool` state query (`hasQueued`) must not take `ref this` (→5002) or spell `this` (→1061); `ref this` method named like a state (`shaped`) →5001: name the action.
- Struct holding `List`/`Arc` is unique: `let x = list[i]`, `var t = this`, lambda reading it →2780 (index in place); move out of field/element →2782 (`.take()`, `removeLast()`); `append(move x)`.
- More unique traps: `move` param is immutable (→2104); unique optional `.value.take()` →2788, `?? continue` →2780 (use `if let`); `List<T>.copy()` of elements holding `Text` →2784 (pass `.span`).
- A value type can't nest itself (use fixed optional fields, `Target.outer1..3`). No `ref` fields (→1004), no move out of `ref` param (→2782), no `ReadOnlySpan` in struct (→3001): hand state over w/ detach/attach.
- Result derived from a `ReadOnlySpan` param or `ref` to a local borrows it (→3003 on return): return indices, or `.copy()` each element (generator's `List<string>` element too).
- A `string` a `ref this` interface method returns from a field (`names[row]`) borrows the conformer; error shows at caller (→3004/3005): `.copy()` before storing. Same for a list filled via `dyn ref` call (→3002).
- `ref this` call inside a borrowing call's arg (`idAt(attachNew(…))`), or nested field passed `ref` to a `dyn ref` call in a loop →3004: bind/read into a local. A span given to a `dyn` call must outlive it.
- Two fields of one struct passed `ref` to one call, or nested receiver (`ui.pipeline.renderer.setDamage(ref …)`) →3005: work in a `ref this` method. Interface method implemented by a `ref this` one says `ref this` (→2814).
- No mutable globals in a library: module `var` →2015, `@threadLocal var` →1069, `static var` →1004. Pass state in (`Table.make(tag:)`); count cost in a `ref this` field or private `ref i64` param (`dumpCounting`).
- Lambda w/ `ref` param: `(ref p) => …` (`p =>` →2853, `ref p =>` →2306). May capture `let`s, not a `var` (→2821) or a `let` holding `List` (→2780: pass a str, rebuild inside).
- Fn values: storing capturing lambda →3223, `dyn` fns →1004, lambda type w/ `fails` →2218, struct w/ fn field isn't sendable (→6017). Take work as a param; never store the closure.
- Fn type carries no `uses` (→1003); only `suspend` is enforced across one (→6005). Declare `uses suspend` up the whole call chain (→6002 names one fn per build).
- Pkg capabilities are `[.fs]`: body calling `Io.run` →6004, even in tests/; signature only declaring `uses process` is fine. Never add `.process` (every app inherits it); test process work from driver/.
- Strings leak once stored: `List<string>` elements & strings in a list's structs are never freed, nor `Utf8.tryDecode` results, nor old values (0.5.8 frees text made in the call, `f(make())`, & a local only compared; `let s = make()` then `f(s)` leaks). Nothing rebuilt per frame (AX tree) may make a string. Never grow a str in a loop (100k-line probe hit 71.5 GB): `StrBuf` or list, join once; per event compare numbers.
- Other leaks: `let arena = Arena()` never freed (`using let`); nor an owned result passed straight into a call (`f(g())`): `let` it first; nor `f(move x)` where `f` borrows: drop the `move`.
- Missing: `List.insert` (append & swap), `List<u8> == List<u8>` (→2208), `string.split` (walk `.bytes`), channel `tryReceive`/`trySend` (sender bumps an `Arc(Atomic(i64))` count). `string` ≠ `Symbol` (`Symbol.intern`, →2832).
- Channels copy items both sides (100k strings: 1.2 ms in, 1.9 out); nothing moves out of a `Mutex` (→3002). Big results: `Arc(move value)`, only the handle crosses.
- Per-OS code: `extern c` blocks in file-level `comptime if Target.os is .macos`; callers' bodies in statement-level one w/ `else` stub on every target (→2902 names `wasm32`). `@link(os:)` alone still emits externs.
- In `comptime if` branches: no `public` type/const/method (→2006/2902; per-OS value = fn), no stub reusing a C name (→2009). Link a framework once: two `@link`s → dyld refuses the binary.
- `extern c` takes C types (`c_uchar`, not `u8`: →2881); compare `c_long`/`c_ulong` after `i64(…)` (→2883); crossing structs need `@cLayout`; data symbol = `c_void* name` (no `@cName`); no pointer out of the block (→1067: use `i64`).
- ``` fences in a `///` doc comment compile as code: describe API use inline.
- `close()` on a `Sender` read by `if let` from a field, then dropping the field: "channel sender dropped twice" (0.5.8). Keep it in a `List`: `links[0].report.close()`, then `links.clear()`.
