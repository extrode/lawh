# 019 — The input view stays an NSTextView

2026-12-23. Replaces the input half of plan 2026-12-11-006 (P8, steps 5 and 6).

**Decision.** The window's hidden input view keeps being an NSTextView. `LawhInputView` subclasses it and overrides one
method, `firstRectForCharacterRange:actualRange:`. The host reads the view's marked range and text after each key and each
wake (`NativeHost.collect`, `Native.inputTaken`) and tells the program `marked` and `text` events.

**Why.** P8 planned an NSView of our own adopting all of NSTextInputClient. The text view already does: dead keys,
press-and-hold, replacement ranges and the emoji picker have worked through it since 0.1. Reading its state needs no
callback, so nothing of ours runs inside AppKit's call except the one method that answers where the caret is.

**Costs.** The system sees only the letter typed last, not the document, so an input method can't convert text already typed.
That needs `attributedSubstringForProposedRange:` and `selectedRange` answered from the text's mirror (T20b has one).

**Found.** An input context that is not active composes out of sight and marks nothing: a driven window, never key, activates
its own before a raw `press:`.
