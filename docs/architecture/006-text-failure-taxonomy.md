# 006 — Text failure taxonomy

Research for spec 008 (text-rendering conformance), 2026-12-11: DeepSeek search/fetch worker, sources fetched on that date. `ver=yes` rows cite a source whose rule text was read; `ver=no` rows are inferred and are not conformance evidence until a test or source confirms them. Public bug reports (section C) were not collected.

## A. Source verification

All URLs below were fetched. "Verified" means HTTP 200 and the page content was returned; where noted, content was read rather than merely retrieved.

| # | URL | Status | What the fetched source says |
|---|---|---|---|---|
| A1 | https://www.unicode.org/reports/tr14/ | verified, read | UAX #14, Unicode 18.0.0, Revision 57, dated 2026-09-01. Rules LB1–LB31 (with LB8a, 12a, 15a–d, 19a, 20a, 21a/b, 23a, 28a, 30a) confirmed in §6. §6.1 = non-tailorable, §6.2 onward = tailorable. |
| A2 | https://www.unicode.org/reports/tr9/ | verified, rules read | UAX #9. P2–P3, X1–X10 (incl. X5a/b/c, X6a), W1–W7, N0–N2, I1–I2, L1–L4 confirmed at the cited headings. L3/L4 are renderer-dependent. |
| A3 | https://www.unicode.org/reports/tr29/ | verified, not read in detail | UAX #29 returned; default grapheme/word boundaries. I did not re-read GB9c text, so GB9c rows below are marked unverified. |
| A4 | https://www.unicode.org/Public/UCD/latest/ucd/auxiliary/LineBreakTest.txt | verified | Version 18.0.0, dated 2026-08-07. 3,178,750 bytes; 19,346 data lines. Format: `<string> (# <comment>)?`; code points in hex separated by `÷` (break) and `×` (no break), line begins and ends with `÷`; comments name the character, its LB class, and the deciding rule. |
| A5 | https://www.unicode.org/Public/UCD/latest/ucd/BidiCharacterTest.txt | verified | Version 18.0.0, dated 2026-02-03. 6,880,771 bytes; 91,707 data lines. Five semicolon-separated fields: code points; paragraph direction; resolved levels; resolved visual order. Tests through L2; B class, L3, L4 out of scope. |
| A6 | https://www.unicode.org/Public/UCD/latest/ucd/BidiTest.txt | URL correct; API fetch anomaly | The `ds-web` fetch returned HTTP 404 for both `latest` and the versioned URL, but `curl -I` returned HTTP 200 and the file downloaded: 7,959,988 bytes. 2,656 `@Levels`/`@Reorder` lines; 490,846 data lines; 256,655 unique input sequences; bitset 1=auto-LTR, 2=LTR, 4=RTL, so 770,241 direction-expanded cases. No URL fix needed; the 404 is a fetcher-size/path artefact. |
| A7 | https://web-platform-tests.org/writing-tests/reftests.html | verified, read | Reftest = test + reference, `rel=match`/`mismatch`, pixel comparison in an 800×600 window, `reftest-wait`, `TestRendered`, `<meta name=fuzzy>` with maxDifference/totalPixels. |
| A8 | https://github.com/web-platform-tests/wpt/tree/master/css/css-text | verified, read | `master` branch exists. Subdirectories include `bidi`, `line-break`, `line-breaking`, `shaping`, `hyphens`, `overflow-wrap`, `white-space`, `word-break`, `text-align`, `text-justify`, `text-spacing-trim`, `writing-system`. |
| A9 | https://www.w3.org/Style/CSS/Test/Fonts/Ahem/ | verified, read | Ahem is public domain, with CC0 waiver where public domain is not recognized. Units per em 1000, ascent 800, descent 200; em square is square; most glyphs are a full em box. Special codepoints: U+0020 no path full advance; U+00A0 no path full advance; U+FEFF no path zero advance; U+200B no path zero advance; U+200C/U+200D zero advance; U+2002 half advance; U+2003 full advance; U+2004 1/3; U+2005 1/4; U+2006 1/6; U+2009 1/5; U+200A 1/10. |
| A10 | https://github.com/harfbuzz/harfbuzz/tree/main/test/shape | verified, read | `main` branch exists. Contains `README.md`, `hb-unicode-encode`, `record-test.sh`, `run-tests.py`, `data/`; workflow is `hb-unicode-encode <hex...> | hb-shape font.ttf`, record with `record-test.sh`. |
| A11 | https://gankra.github.io/blah/text-hates-you/ | verified, retrieved only | HTTP 200, 24 KB returned. I did not analyse the content, so no claim below depends on it. |
| A12 | https://lord.io/text-editing-hates-you-too/ | verified, retrieved only | HTTP 200, 13 KB returned. Content not analysed. |
| A13 | https://www.w3.org/TR/css-text-3/ | verified, retrieved only | HTTP 200, 142 KB returned. Content not analysed; rows depending on its normative text are marked unverified. |

No URL required correction. Section A6 is the only anomaly: the canonical URL is valid; the fetch API failed on it.

## B. Taxonomy (223 rows)

Notation: input cells are Unicode code points in hex (e.g. `0061 0301` = U+0061 U+0301). `×` = no break, `÷` = break, matching the Unicode test-file notation. Source keys map to the verified URLs in section A. `ver=yes` means the cited source was fetched and the relevant rule/text was read; `no` means the expectation is inferred or comes from a source I retrieved but did not read. Rows marked `no` are therefore not conformance evidence.

### B.1 UAX #14 rules (one per rule, B001–B053)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B001 | LB2 | break before first character | `0061` | `× 0061 ÷`; no break at sot | A1 | yes |
| B002 | LB3 | no break at eot | `0061` | `÷` after last character | A1 | yes |
| B003 | LB4 | no mandatory break after BK | `2028 0061` | `2028 ! 0061`; break after LINE SEPARATOR | A1 | yes |
| B004 | LB5 | break between CR and LF | `000D 000A` | `000D × 000A`; no break inside CRLF | A1 | yes |
| B005 | LB5 | CR/LF/NL not mandatory | `000D 0061` and `0085 0061` | break after CR; break after NEL | A1 | yes |
| B006 | LB6 | break before hard break | `0061 000A` | `0061 × 000A` | A1 | yes |
| B007 | LB7 | break before SP | `0061 0020` | `0061 × 0020` | A1 | yes |
| B008 | LB7 | break before ZW | `0061 200B` | `0061 × 200B` | A1 | yes |
| B009 | LB8 | no break after ZW+spaces | `200B 0020 0061` | `200B × 0020 ÷ 0061`; break after last space | A1 | yes |
| B010 | LB8a | break after ZWJ | `0061 200D 0062` | `0061 200D × 0062` | A1 | yes |
| B011 | LB9 | break inside combining sequence | `0061 0301 0062` | `0061 0301 × 0062`; cluster treated as `a` | A1 | yes |
| B012 | LB9 | CM at sot mishandled | `0301 0061` | leading CM treated as AL; `0301 × 0061` | A1 | yes |
| B013 | LB11 | break around WJ | `0061 2060 0062` | `0061 × 2060 × 0062` | A1 | yes |
| B014 | LB12 | break after GL | `00A0 0062` | `00A0 × 0062` | A1 | yes |
| B015 | LB12a | break before GL | `0061 00A0` | `0061 × 00A0` | A1 | yes |
| B016 | LB12a | over-applied before GL after SP | `0020 00A0` | `0020 ÷ 00A0`; SP override allows break | A1 | yes |
| B017 | LB13 | break before CL | `0061 007D` | `0061 × 007D` | A1 | yes |
| B018 | LB13 | break before CP | `0061 0029` | `0061 × 0029` | A1 | yes |
| B019 | LB13 | break before EX | `0061 0021` | `0061 × 0021` | A1 | yes |
| B020 | LB13 | break before SY | `0061 002F` | `0061 × 002F` | A1 | yes |
| B021 | LB14 | break after OP with spaces | `0028 0020 0061` | `0028 × 0020 × 0061`; no break after opener | A1 | yes |
| B022 | LB15a | break after initial Pi | `201C 0061` | `201C × 0061`; initial quotation stays | A1 | yes |
| B023 | LB15b | break before final Pf | `0061 201D 0020` | `0061 × 201D` | A1 | yes |
| B024 | LB15c | no break before decimal mark | `0020 002E 0035` | `0020 ÷ 002E 0035`; break before `.5` | A1 | yes |
| B025 | LB15d | break before IS | `0061 002C` | `0061 × 002C` | A1 | yes |
| B026 | LB16 | break after CL/CP before NS | `0029 0020 3005` | `0029 × 0020 × 3005` | A1 | yes |
| B027 | LB17 | break inside em-dash pair | `2014 0020 2014` | `2014 × 0020 × 2014` | A1 | yes |
| B028 | LB18 | no break after SP | `0061 0020 0062` | `0061 × 0020 ÷ 0062` | A1 | yes |
| B029 | LB19 | break around unresolved QU | `0061 0022 0062` | no break before non-initial QU or after non-final QU | A1 | yes |
| B030 | LB19a | quotation handling ignores East Asian width | `4E00 0022 4E01` vs `0061 0022 0062` | East Asian context permits break around QU; Latin does not | A1 | yes |
| B031 | LB20 | no break around unresolved CB | `0061 FFFC 0062` | `÷ FFFC ÷`; break both sides | A1 | yes |
| B032 | LB20a | break after word-initial hyphen | `0020 002D 0061` | `0020 ÷ 002D × 0061`; hyphen stays with word | A1 | yes |
| B033 | LB21 | break before BA (soft hyphen) | `0061 00AD` | `0061 × 00AD`; opportunity after SHY | A1 | yes |
| B034 | LB21 | break before HH | `0061 2010` | `0061 × 2010` | A1 | yes |
| B035 | LB21 | break before HY | `0061 002D` | `0061 × 002D` | A1 | yes |
| B036 | LB21 | break before NS | `0061 3005` | `0061 × 3005` | A1 | yes |
| B037 | LB21 | break after BB | `00B4 0061` | `00B4 × 0061` | A1 | yes |
| B038 | LB21a | break after Hebrew hyphen | `05D0 002D 0061` | `05D0 002D × 0061` | A1 | yes |
| B039 | LB21b | break between solidus and Hebrew | `002F 05D0` | `002F × 05D0` | A1 | yes |
| B040 | LB22 | break before ellipsis | `0061 2026` | `0061 × 2026` | A1 | yes |
| B041 | LB23 | break letter/digit | `0061 0031` and `0031 0061` | no break in either direction | A1 | yes |
| B042 | LB23a | break PR/ID and ID/PO | `0024 4E00` and `4E00 0025` | no break in either direction | A1 | yes |
| B043 | LB24 | break PR/PO and letters | `0024 0061`, `0061 0025` | no break in either direction | A1 | yes |
| B044 | LB25 | break inside numeric expression | `0024 0028 0031 002C 0032 0029` | no break inside `$(1,2)` | A1 | yes |
| B045 | LB26 | break inside Hangul block | `1100 1161 11A8` | no break inside JL+JV+JT block | A1 | yes |
| B046 | LB27 | break Hangul block/PO, PR/Hangul | `AC00 0025`, `0024 AC00` | no break in either direction | A1 | yes |
| B047 | LB28 | break between alphabetics | `0061 0062` | `0061 × 0062` | A1 | yes |
| B048 | LB28a | break inside Indic conjunct | `0915 094D 0937` | `0915 × 094D × 0937`; no break in orthographic syllable | A1 | yes |
| B049 | LB29 | break IS/letter | `002E 0061` | `002E × 0061` (e.g. `e.g.`) | A1 | yes |
| B050 | LB30 | break around ASCII parentheses | `0061 0028`, `0029 0061` | no break; but `0061 ÷ FF08` and `FF09 ÷ 0061` for East Asian parentheses | A1 | yes |
| B051 | LB30a | RI pairing parity | `1F1E6 1F1E7 1F1E8` | `RI1 × RI2 ÷ RI3`; break before odd RI | A1 | yes |
| B052 | LB30a | break between EB and EM | `1F469 1F3FD` | `EB × EM` | A1 | yes |
| B053 | LB31 | missing break-everywhere fallback | `4E00 4E01` | `÷` between ideographs | A1 | yes |

### B.2 UAX #9 rule families (B054–B088)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B054 | P2–P3 | paragraph direction ignored | `05D0 0061` (auto) | paragraph level 1 (first strong is R) | A2 | yes |
| B055 | P2 | first strong found inside isolate | `2067 05D0 2069 0061` (auto) | level 0; P2 skips isolate content | A2 | yes |
| B056 | P3 | AL treated as L | `0627 0061` (auto) | level 1; AL/R give RTL paragraph | A2 | yes |
| B057 | X1 | stack not initialised | start of paragraph | initial stack = paragraph level, no overrides | A2 | yes |
| B058 | X2–X3 | RLE/LRE level wrong | `202B 0061 202C` | RLE pushes to level 1; `a` resolves to level 2 | A2 | yes |
| B059 | X4–X5 | RLO/LRO override wrong | `202E 0061 202C` | `a` overridden to R, level 1 | A2 | yes |
| B060 | X5a | RLI not pushing odd level | `2067 05D0 2069` | Hebrew at level 1 inside RLI | A2 | yes |
| B061 | X5b | LRI not pushing even level | `2066 05D0 2069` | Hebrew at even level (2→3 after I1) | A2 | yes |
| B062 | X5c | FSI direction not resolved | `2068 05D0 2069` | FSI behaves as RLI here | A2 | yes |
| B063 | X6 | BN/explicit codes get no level | `202A 0062 202C` | characters assigned levels before X9 removal | A2 | yes |
| B064 | X6a | PDI level resets to paragraph | `2067 05D0 2069` | PDI gets level of matching initiator | A2 | yes |
| B065 | X7 | PDF does not pop | `202B 0061 202C 0062` | PDF terminates RLE; `b` at level 0 | A2 | yes |
| B066 | X8 | unmatched embedding survives paragraph | `202B 0061` | all embeddings terminated at paragraph end | A2 | yes |
| B067 | X9 | removed controls still affect runs | `202B 0061 202C` | RLE/PDF removed before implicit processing | A2 | yes |
| B068 | X10 | isolating run sequence split wrong | `2067 05D0 2069 0061` | isolate initiator, contents, PDI, following text form appropriate isolating run sequences | A2 | yes |
| B069 | W1 | NSM not inheriting previous type | `0061 0301` | NSM becomes L | A2 | yes |
| B070 | W1 | NSM after initiator/PDI | `2067 0301` | NSM becomes ON (not R) | A2 | yes |
| B071 | W2 | EN after AL not changed | `0627 0031` | EN → AN | A2 | yes |
| B072 | W3 | AL not changed to R | `0627 0061` | AL → R before implicit resolution | A2 | yes |
| B073 | W4 | ES between ENs | `0031 002C 0032` | `,` → EN | A2 | yes |
| B074 | W4 | CS between matching numbers | `0661 002C 0662` | `,` → AN | A2 | yes |
| B075 | W5 | ET not absorbed by EN | `0025 0031` | `%` → EN | A2 | yes |
| B076 | W6 | leftover ES/CS/ET not ON | `0061 002C 0062` | `,` → ON | A2 | yes |
| B077 | W7 | EN not changed after L | `0061 0031` | EN → L | A2 | yes |
| B078 | N0 | bracket pair not resolved | `0061 0028 05D0 0029` | bracket pair takes R direction from enclosed strong R | A2 | yes |
| B079 | N0 | nested bracket pairs | `0028 0028 05D0 0029 0029` | pairs processed in opening order; outer sees resolved inner | A2 | yes |
| B080 | N1 | neutral run not taking surrounding direction | `0061 0020 0062` | space becomes L | A2 | yes |
| B081 | N1 | numbers not treated as R | `0031 0020 0032` | space between ENs becomes R | A2 | yes |
| B082 | N2 | remaining neutral not embedding direction | `0061 0020 05D0` | neutral takes embedding direction (level 0 → L) | A2 | yes |
| B083 | I1 | wrong level increment at even level | `0061 05D0 0031` | R→+1, EN/AN→+2 | A2 | yes |
| B084 | I2 | wrong level increment at odd level | `05D0 0061` at level 1 | L/EN/AN→+1 | A2 | yes |
| B085 | L1 | trailing space not reset | `0061 0020` end of line | trailing SP reset to paragraph level | A2 | yes |
| B086 | L1 | segment separator not reset | `0061 0009` end of line | tab (S) reset to paragraph level | A2 | yes |
| B087 | L2 | visual reordering wrong | `0061 05D0 05D1 0062` | Hebrew run reversed within LTR line | A2 | yes |
| B088 | L3 | combining marks left before RTL base | `05D0 05B0` | mark/base order reversed for rendering | A2 | yes |
| B089 | L4 | mirrored glyph not used | `0028 05D0 0029` in RTL | U+0028 rendered as `)`, U+0029 as `(` | A2 | yes |

### B.3 Indic, Myanmar, Tibetan, Thai (B090–B106)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B090 | GB9c Indic conjunct | break inside conjunct | `0915 094D 0937` | one grapheme cluster; no break | A3 | no |
| B091 | GB9c extended | nukta between consonant and linker | `0915 093C 094D 0937` | one cluster; no break | A3 | no |
| B092 | Devanagari reph | reph not reordered above cluster | `0930 094D 0915` | reph glyph above following consonant; no break | none | no |
| B093 | Devanagari pre-base matra | i-matra not moved left | `0915 093F` | matra glyph left of consonant, logical order after | none | no |
| B094 | Devanagari reph+matra | both reorderings interact incorrectly | `0930 094D 0915 093F` | reph above, i-matra left; caret maps correctly | none | no |
| B095 | Devanagari half form | half-form not substituted | `0915 094D 0915` | first consonant half-form, conjunct ligature | none | no |
| B096 | Myanmar kinzi | kinzi not placed above base | `1004 103A 1039 1000` | kinzi above following base; no break | A1 (LB9) | yes |
| B097 | Myanmar medial/vowel | medial and E vowel not reordered | `1000 103D 1031` | medial ya and E vowel placed per Myanmar shaping | none | no |
| B098 | Myanmar cluster break | break inside stacked cluster | `1000 1039 1000` | no break; one cluster | A1 (LB9) | yes |
| B099 | Tibetan stack | subjoined consonant detached | `0F40 0F90` | vertical stack; no break | A1 (LB9) | yes |
| B100 | Tibetan tsek | break before tsek | `0F40 0F0B` | `0F40 × 0F0B`; break after tsek | A1 | yes |
| B101 | Thai tone mark | tone mark separated from base | `0E01 0E49` | no break; mark above base | A1 (LB9) | yes |
| B102 | Thai SARA AM | nikhahit/SARA AA decomposition mishandled | `0E01 0E33` | no break; decomposed/reordered glyphs | none | no |
| B103 | Thai dictionary | no word boundaries in unspaced Thai | `0E01 0E32 0E23 0E17 0E14` | dictionary-derived break opportunities; default SA→AL gives none | A1 §8.2 | yes |
| B104 | Lao | Lao vowel/tone reordering | `0E81 0EB2` | vowel attached, no break | none | no |
| B105 | Khmer coeng | coeng stack split | `1780 17D2 1781` | subscript consonant; no break | A1 (LB9) | yes |
| B106 | Brahmic virama | break at final virama | `0915 094D 0020` | no break before virama; cluster kept | A1 (LB9/LB28a) | yes |

### B.4 Hebrew and Arabic (B107–B121)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B107 | Hebrew niqqud | niqqud detached or reordered wrongly | `05D0 05B0 05BC` | marks stay with base; canonical order preserved | A1 (LB9) | yes |
| B108 | Hebrew niqqud break | break between base and point | `05D0 05B0 0020` | `05D0 05B0 × 0020`; no break before space? (space break is after) | A1 | yes |
| B109 | Hebrew cantillation | cantillation mark split | `05D0 0591` | mark attached; no break | A1 (LB9) | yes |
| B110 | Hebrew maqaf | break around maqaf | `05D0 05BE 05D1` | maqaf class BA: no break before, break after | A1 | yes |
| B111 | Arabic lam-alef | mandatory ligature not formed | `0644 0627` | one `لا` ligature glyph for two code points | none | no |
| B112 | lam-alef caret | caret inside ligature at invalid offset | `0644 0627` with caret at offset 1 | caret snaps to ligature boundary or cluster midpoint, never mid-glyph | none | no |
| B113 | lam-alef partial selection | half-ligature selection broken | select `0644` only | selection/render must keep cluster coherent; no glyph corruption | none | no |
| B114 | lam-alef hamza | hamza form not selected | `0644 0623` | `لأ` ligature | none | no |
| B115 | kashida/tatweel | tatweel treated as break opportunity | `0643 0640 062A` | no break; tatweel joins | A1 (LB9? CM) | no |
| B116 | kashida justification | justification inserts spaces instead of kashida | `0643 062A 0627 0628` with justify | elongation via kashida where required by justification mode | none | no |
| B117 | Arabic ZWJ | joining not preserved | `0628 200D 0628` | cursive joined forms across ZWJ; no break after ZWJ | A1 (LB8a) | yes |
| B118 | Arabic ZWNJ | joining not broken | `0628 200C 0628` | isolated/initial forms, no ligature | none | no |
| B119 | Arabic diacritic | fatha misplaced or breaks | `0628 064E` | mark above preceding letter; no break | A1 (LB9) | yes |
| B120 | Arabic number in RTL | number order wrong | `0627 0031 0032` | digits stay LTR as a unit inside RTL text | A2 (W2/W7/I) | yes |
| B121 | Arabic parenthesis mirroring | brackets not mirrored | `0028 0627 0029` in RTL | visual `)` … `(` | A2 (L4) | yes |

### B.5 CJK and Korean (B122–B135)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B122 | CJK ideograph break | over-restrictive breaking | `4E00 4E01` | break allowed between ideographs | A1 (LB31) | yes |
| B123 | kinsoku closing | break before closing punctuation | `4E00 3002` | `4E00 × 3002` | A1 (LB13) | yes |
| B124 | kinsoku opening | break after opening punctuation | `300C 4E00` | `300C × 4E00` | A1 (LB14) | yes |
| B125 | small kana | break before small kana | `30A2 30A1` | `30A2 × 30A1` (NS) | A1 (LB21) | yes |
| B126 | CJK punctuation pair | break between comma and full stop | `3001 3002` | no break (CL/CP behavior) | A1 (LB13) | yes |
| B127 | hanging punctuation | punctuation not allowed to hang | `4E00 3002` at line end | closing punctuation may hang per CSS setting | A13 | no |
| B128 | line-break strict | middle dot break allowed under strict | `30FB` between ideographs, `line-break: strict` | stricter kinsoku; no break around U+30FB | A13 | no |
| B129 | ideographic space | no break after U+3000 | `4E00 3000 4E01` | break after ideographic space | A1 (LB18) | yes |
| B130 | Korean syllable | break inside Hangul syllable | `AC00 D7A3` | no break inside syllable block | A1 (LB26) | yes |
| B131 | Korean keep-all | break between Hangul words | `AC00 AC01`, `word-break: keep-all` | no intra-word break; breaks at spaces only | A13 | no |
| B132 | Korean jamo | break inside jamo sequence | `1100 1161` | no break (JL×JV) | A1 (LB26) | yes |
| B133 | Korean+Latin | missing break between Hangul and Latin | `AC00 0061` | break allowed (ID/AL not prohibited) | A1 (LB31) | yes |
| B134 | CJK justification | inter-character spacing distributed wrongly | `4E00 4E01` justified | expansion between ideographs, not inside punctuation | A13 | no |
| B135 | CJK ellipsis | ellipsis split from cluster | `2026 2026` | no break inside ellipsis run | A1 (LB22) | yes |

### B.6 Emoji (B136–B147)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B136 | keycap | keycap split from digit | `0031 20E3` | one emoji cluster; no break | none | no |
| B137 | keycap+VS16 | VS16 breaks cluster | `0023 FE0F 20E3` | one `#️⃣` cluster | none | no |
| B138 | tag flag | tag sequence split | `1F3F4 E0067 E0062 E0065 E006E E0067 E007F` | one England flag; no break inside tags | none | no |
| B139 | ZWJ family | break inside ZWJ sequence | `1F469 200D 1F469 200D 1F467 200D 1F466` | one family cluster; no break | A1 (LB8a) | yes |
| B140 | skin modifier | modifier detached | `1F44D 1F3FD` | one cluster; modifier does not break | A1 (LB30a EB×EM) | yes |
| B141 | VS15 | text presentation ignored | `2764 FE0E` | text-style heart; no emoji presentation | none | no |
| B142 | VS16 | emoji presentation ignored | `2764 FE0F` | emoji-style heart | none | no |
| B143 | RI flag | flag split into two RIs | `1F1E8 1F1E6` | one flag; `RI × RI` | A1 (LB30a) | yes |
| B144 | odd RI | lone RI merged with following flag | `1F1E8 1F1E6 1F1E8` | flag + lone RI; break before third | A1 | yes |
| B145 | ZWJ line break | break after ZWJ inside emoji | `1F469 200D 1F4BB` | `200D ×` following char | A1 (LB8a) | yes |
| B146 | emoji+letter | emoji cluster absorbs following letter | `1F600 0061` | separate clusters; break allowed | A1 (LB31) | yes |
| B147 | emoji fallback | mark fallback splits emoji | `1F3F4 E0067 ...` with fallback font | replacement/fallback must not break cluster mid-sequence | none | no |

### B.7 Layout, metrics, sizes, performance (B148–B167)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B148 | tall Thai mark | mark clipped by line box | `0E01 0E49`, `line-height: 1em` | line box must grow or mark must overflow visibly; no silent clipping | none | no |
| B149 | Tibetan stack | stack clipped by tight line-height | `0F40 0F90`, `line-height: 1em` | stack accommodated/overflow visible | none | no |
| B150 | Zalgo | many combining marks clipped | `0061 0300 0301 ... 0313` (20 marks) | line box grows or overflow policy explicit; no crash | none | no |
| B151 | line-height < font | ascender/descender clipped | `line-height: 0.5` with `0061` | ink may overlap but layout must not corrupt | A13 | no |
| B152 | line-height 0 | zero-height line box | `line-height: 0` | no division by zero; text still layout-able | A13 | no |
| B153 | font-size 0 | zero-size text mishandled | `font-size: 0` | zero advance/height; no crash or NaN | none | no |
| B154 | font-size 0.01 | subpixel size rounds to zero | `font-size: 0.01px` | deterministic rounding; no divide-by-zero | none | no |
| B155 | font-size 2000 | huge metrics overflow | `font-size: 2000px` | no 16-bit metric overflow; layout finite | none | no |
| B156 | width 0 | infinite line count or loop | container width 0, `0061 0062` | each cluster on its own line or overflow; terminates | none | no |
| B157 | width NaN | NaN propagates | container width `NaN` | invalid value ignored/clamped; no hang | A13 | no |
| B158 | width negative | negative available width | container width `-1px` | clamped to 0; no reversed/negative line boxes | A13 | no |
| B159 | re-wrap oscillation | resize toggles break indefinitely | width alternating ±1px around a break opportunity | layout converges; no feedback loop | none | no |
| B160 | 1 MB paragraph | stack overflow or quadratic time | one 1,048,576-character paragraph | linear-ish layout, no crash | none | no |
| B161 | 100k lines | per-line allocation blowup | 100,000 lines of `0061` | bounded memory/time; no O(n²) blowup | none | no |
| B162 | alternating bidi | run splitting per character | `0061 05D0 0062 05D1 ...` | correct visual order at every boundary | A2 | yes |
| B163 | deep isolates | stack overflow past 125 | 126 × `2066` + `0061` + 126 × `2069` | overflow isolates handled per X5a/b; no crash | A2 | yes |
| B164 | deep embeddings | explicit level overflow | 126 × `202A` + `0061` + 126 × `202C` | overflow embedding ignored per X2; no crash | A2 | yes |
| B165 | fallback mark | mark positioned on wrong font metrics | `0061 0301` where base font lacks U+0301 | mark attaches to base; fallback metrics do not detach it | none | no |
| B166 | mark over line box | mark extends beyond clip | `0061 0301` with `overflow: hidden` | defined clipping; no mark/base split | none | no |
| B167 | Ahem metrics | test font metrics wrong | U+0041 in Ahem at 100px | advance 100px, ascent 80px, descent 20px | A9 | yes |

### B.8 Encoding, controls, newlines (B168–B190)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B168 | invalid UTF-8 | overlong sequence accepted | bytes `C0 AF` | two U+FFFD replacements (or one per maximal subpart) | none | no |
| B169 | invalid UTF-8 | truncated sequence accepted | bytes `E2 82` | U+FFFD; no OOB read | none | no |
| B170 | lone high surrogate | surrogate rendered as glyph | `D800` | U+FFFD replacement; no crash | none | no |
| B171 | lone low surrogate | surrogate rendered as glyph | `DC00` | U+FFFD replacement; no crash | none | no |
| B172 | valid surrogate pair | pair treated as two chars | `D83D DE00` | single U+1F600 | none | no |
| B173 | NUL | NUL truncates string | `0061 0000 0062` | NUL rendered as control/notdef; text after NUL not dropped | none | no |
| B174 | control char | C0 control has no glyph | `0001` | visible replacement or zero-width per policy; no crash | none | no |
| B175 | BOM start | BOM rendered as glyph | `FEFF 0061` | BOM zero-width/stripped at start | none | no |
| B176 | BOM mid-text | BOM causes break | `0061 FEFF 0062` | ZWNBSP; no break at BOM | none | no |
| B177 | tab | tab width/origin wrong | `0061 0009 0062` | tab advances to next tab stop; no break inside tab | A1 (LB? BA) | no |
| B178 | tab in bidi | tab reordered as neutral | `05D0 0009 05D1` | tab treated as S; reset per L1 | A2 (L1) | yes |
| B179 | CR | CR not break | `0061 000D 0062` | mandatory break after CR | A1 (LB5) | yes |
| B180 | LF | LF not break | `0061 000A 0062` | mandatory break after LF | A1 | yes |
| B181 | CRLF | double break for CRLF | `0061 000D 000A 0062` | one break, after LF; CR×LF | A1 | yes |
| B182 | U+2028 | line separator not break | `0061 2028 0062` | mandatory break after U+2028 (BK) | A1 | yes |
| B183 | U+2029 | paragraph separator handling | `0061 2029 0062` | paragraph break; bidi paragraph split | A1/A2 | yes |
| B184 | VT | vertical tab not break | `0061 000B 0062` | break after VT (BK; recommended per UTS55) | A1 | yes |
| B185 | FF | form feed not break | `0061 000C 0062` | break after FF (BK) | A1 | yes |
| B186 | NEL | NEL not break | `0061 0085 0062` | break after NEL (NL) | A1 | yes |
| B187 | trailing whitespace | trailing spaces measured at line end | `0061 0020` at wrap | trailing spaces hang/are trimmed; width excludes them | A1/A13 | no |
| B188 | caret at line end | caret cannot be placed after trailing space | `0061 0020` with caret at end | caret position defined at line end | none | no |
| B189 | ellipsis mid-cluster | truncation splits grapheme | `0061 0301` with `text-overflow: ellipsis` | ellipsis replaces whole cluster, not base alone | A13 | no |
| B190 | ellipsis after ZWJ | truncation splits emoji | `1F469 200D 1F4BB` truncated | ellipsis respects cluster boundary | none | no |

### B.9 Hit-testing, selection, justification (B191–B200)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B191 | hit-test wrap point | click at line end maps to wrong char | `0061 0062` wrapped between them; click at end of first line | maps to last char of first line or first of next per affinity | none | no |
| B192 | hit-test bidi boundary | click between directional runs maps wrong | `0061 05D0` | caret index follows logical position, not visual x only | A2 | yes |
| B193 | hit-test ligature | click inside ligature picks wrong offset | `0644 0627` | offset snaps to cluster boundary | none | no |
| B194 | selection across bidi | visual selection splits logical range | select from `0061` to `0062` in `0061 05D0 0062` | logical selection contiguous; visual highlight may be discontiguous | A2 | yes |
| B195 | soft hyphen | break at SHY shows hyphen | `0061 00AD 0062` wrapped | break after SHY; hyphen glyph shown only at break | A1 | yes |
| B196 | SHY at line start | leading hyphen after wrap | `00AD 0062` | no hyphen at line start | A1 | yes |
| B197 | hyphenation | dictionary hyphenation missing | `0068 0079 0070 0068 0065 006E 0061 0074 0069 006F 006E` | language hyphenation opportunities | A13 | no |
| B198 | letter-spacing | spacing applied inside cluster | `0061 0301` with `letter-spacing: 1em` | spacing between clusters, not between base and mark | A13 | no |
| B199 | word-spacing | NBSP treated as word space | `0061 00A0 0062` with `word-spacing` | NBSP not expanded | A13 | no |
| B200 | justification | last line justified | `0061 0062` with `text-align: justify` | last line not justified (unless text-align-last) | A13 | no |

### B.10 Test-harness conformance (B201–B210)

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B201 | LineBreakTest parser | comment/rule field parsed as data | `× 0061 ÷ # × [2.0] ...` | ignore `#` and after; parse only ×/÷ and hex | A4 | yes |
| B202 | LineBreakTest count | missing cases | file | 19,346 data lines executed | A4 | yes |
| B203 | BidiCharacterTest fields | wrong field order | `0061 05D0;0;0 1;1 0` | code points; direction; levels; visual order | A5 | yes |
| B204 | BidiCharacterTest count | missing cases | file | 91,707 data lines executed | A5 | yes |
| B205 | BidiTest directives | @Levels/@Reorder state not applied | `@Levels: 0 1` then data | directive applies to following data lines | A6 | yes |
| B206 | BidiTest bitset | direction bits misread | bitset `7` | run all three directions (auto, LTR, RTL) | A6 | yes |
| B207 | BidiTest count | only one case per line | 490,846 data lines | 770,241 direction-expanded cases | A6 | yes |
| B208 | Ahem assumptions | Ahem not used for metrics | U+0041 at 100px | 100px advance, 80/20 ascent/descent | A9 | yes |
| B209 | WPT reftest viewport | comparison viewport wrong | reftest | 800×600 including scrollbars | A7 | yes |
| B210 | HarfBuzz shape test | hb-shape input encoding wrong | `41 42 43 627` | U+0041 U+0042 U+0043 U+0627, one line of glyph IDs/positions | A10 | yes |


### B.11 Line-breaking bugs from public trackers (B211–B214)

Added by T2b of spec 008 (2026-12-11). Searches run (read-only REST, bug summaries and first comments read): bugs.webkit.org `quicksearch` "line break UAX 14", "line-break opportunity", "soft wrap opportunity", "word-break break-all"; bugzilla.mozilla.org "line break opportunity", "UAX #14", "line breaker UAX #14", "line breaking Unicode", "soft wrap" (nothing relevant); bugs.documentfoundation.org "line break UAX14", "line break unicode" (nothing relevant); unicode-org.atlassian.net ICU Jira search needs a login (not searched); issues.chromium.org returns a script shell with no bug text (Chromium 1472702 is known only through the WebKit report that cites it). Bugs about CSS properties (`word-break`, ruby, `<wbr>`, line-clamp) are not UAX #14 failures and were left out.

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B211 | LB13/LB31, EX at start | EX held to the next letter: `!ABC` is one unbreakable word | `0021 0041 0042` | `0021 ÷ 0041 × 0042`; LB13 stops breaks before EX, not after it | https://bugs.webkit.org/show_bug.cgi?id=260139 (cites Chromium 1472702) | yes |
| B212 | LB31 after SY | no break after a slash before a Latin letter | `0062 002F 0061` | `0062 × 002F ÷ 0061` | https://bugs.webkit.org/show_bug.cgi?id=83934 | yes |
| B213 | LB31 ASCII fast path | the slash break depends on whether the letters are ASCII | `00E9 002F 0070` and `0070 002F 00E9` | both `× 002F ÷` | https://bugs.webkit.org/show_bug.cgi?id=262497 | yes |
| B214 | LB19a, CJK quotes | quotation marks beside ideographs never break | `4E5D 201C 7532` and `7532 201D 4E01` | `4E5D ÷ 201C × 7532`; `7532 × 201D ÷ 4E01` | https://bugs.webkit.org/show_bug.cgi?id=37543 | yes |

### B.12 Hyphenation, justification and ellipsis bugs from public trackers (B215–B223)

Added by T7/T8 of spec 008 (2026-12-11) for steps 6–8. Sources: bugs.webkit.org and bugzilla.mozilla.org reports on hyphenation, justification and text overflow, each fetched and read (`tmp/008/bugreports.md`). Left out: Mozilla 1283222 (out-of-flow frames, no DOM in Lawh), WebKit 329149 (`line-clamp`, a CSS property) and one WebKit report that failed to load.

| id | area | failure | minimal input | expected | src | ver |
|---|---|---|---|---|---|---|
| B215 | hyphenation, explicit SHY | dictionary points used in a word that has a soft hyphen | `supercalifragilistic` `00AD` `expialidocious`, hyphenation on, narrow | the only break is after `00AD` | https://bugzilla.mozilla.org/show_bug.cgi?id=1056516 (dup 1323218) | yes |
| B216 | hyphenation, U+002D | dictionary hyphen inside a word that already has U+002D | `flow-relative`, hyphenation on, with and without leading spaces | the only break is after `002D` | https://bugzilla.mozilla.org/show_bug.cgi?id=1476437 | yes |
| B217 | soft hyphen at a run end | U+00AD that ends a run (text node) is no break | `0061 0062 00AD` then `05D0 05D1` as a run of its own | a break after `00AD`, shown with a hyphen | https://bugs.webkit.org/show_bug.cgi?id=56269 | yes |
| B218 | hyphen glyph | U+2010 drawn though the font has no glyph for it | a hyphenated break, the font missing `2010` | the hyphen is `002D` | https://bugzilla.mozilla.org/show_bug.cgi?id=476378 | yes |
| B219 | breaks after U+002D | measured min-content and laid-out breaks disagree | `2020-` sixteen times | min-content equals the widest laid-out line at that width | https://bugzilla.mozilla.org/show_bug.cgi?id=1674204 | yes |
| B220 | justification, last line | last line justified | `0061 0062 0020 0063 0064`, justified, one line | not widened, drawn from the start edge | https://bugs.webkit.org/show_bug.cgi?id=320944 | yes |
| B221 | justification, forced break | line ended by a forced break justified | `0061 0062 0020 0063 0064 000A …`, justified | the line before `000A` not widened | https://bugs.webkit.org/show_bug.cgi?id=208761 | yes |
| B222 | ellipsis, RTL | RTL ellipsis cuts the logical start | `05D0 05D1 05D2 05D3` overflowing, ellipsis on | keeps `05D0 05D1`, ellipsis at the left edge | https://bugs.webkit.org/show_bug.cgi?id=164999 | yes |
| B223 | ellipsis, bidi | mixed-direction line: grapheme-aligned logical prefix or visual clipping (disputed; maintainers say visual is per spec) | an LTR line ending in RTL text, overflowing | decided against CoreText (step 12) | https://bugzilla.mozilla.org/show_bug.cgi?id=883884 | yes |
