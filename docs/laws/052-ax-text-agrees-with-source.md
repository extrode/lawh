---
id: L052
title: AX text agrees with the source
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn
---

## Statement
AXNumberOfCharacters is the source's UTF-16 length; AXStringForRange(r) is the source's text at r;
AXRangeForLine(AXLineForIndex(i)) contains i; AXSelectedTextRanges are the view's selections in UTF-16 units
(spec 018 R18, R19, R19a). Outside the pushed mirror this holds after the `axMiss` frame until T20c.

## Counterexample looks like
VoiceOver reads a line that differs from the source after an edit, or AXNumberOfCharacters counts bytes instead
of UTF-16 units.
