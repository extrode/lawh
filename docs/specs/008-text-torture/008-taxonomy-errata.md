# 008 — Taxonomy errata
Rows of `docs/architecture/006-text-failure-taxonomy.md` whose expected result disagrees with Unicode 18.0.0 (rule text and LineBreakTest.txt). `LineBreaks` is right in each; the row tests assert the correct result. Found by T2 rows.

| row | claim | the rule that decides | correct result |
|---|---|---|---|
| B030 | `4E00 0022 4E01`: an East Asian context permits a break around QU | U+0022 is plain QU (neither Pi nor Pf). LB19 (LineBreakTest.txt rules 19.01 and 19.02) forbids breaks on both sides of a plain QU; the East Asian exception of LB19a is for Pi and Pf quotes only | `4E00 × 0022 × 4E01`, the same as `0061 × 0022 × 0062` |
| B130 | `AC00 D7A3`: no break inside a syllable block | AC00 is H2 and D7A3 is H3, two precomposed syllables. LB26 allows only H2 × JV/JT and H3 × JT; no rule joins H2 and H3, so LB31 breaks | `AC00 ÷ D7A3` |

Checked and correct (no erratum): B098 `1000 1039 1000` and B105 `1780 17D2 1781`. For line breaking, LB1 turns U+1039 and U+17D2 (SA, Mn) into CM, LB9 attaches them, LB28 joins the letters: no break. For grapheme clusters, 18.0.0 lists U+1039 and U+17D2 as InCB=Linker and the letters as InCB=Consonant (DerivedCoreProperties.txt), so GB9c makes each text one cluster. The row cites LB9 only; LB1 and LB28 take part too.
