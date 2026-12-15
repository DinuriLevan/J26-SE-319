# PP2 handwriting stroke count and order

The practice pad records one ordered list of local canvas points for each primary pointer contact. The pointer ID tracks the active contact and the list index preserves its order. A cancelled contact is discarded. A second simultaneous pointer cannot add to the active stroke. A stationary tap is kept for i/j dots. Clear, retry and character changes discard the attempt.

The rule registry uses the exact paths in CharacterStrokeRepository, which also supplies the demonstration. Component numbers in this document follow the demonstration step numbers. The count check distinguishes accepted pen contacts from logical components. Consecutive fragments can be joined for matching when their endpoints are within 0.065 units in the normalized letter box. At most three fragments can represent one component. The validator never merges a point-like dot into a long stroke. Explicit joined alternatives compare the combined footprint as one physical stroke.

Point sets share the letter's bounding box and are resampled by path length. Width and height are normalized separately for component matching, with a minimum axis scale of 22% of the longest side to stabilize very narrow letters. The matcher compares nearest-point distances in both directions. A maximum distance of 0.12 letter spans and an assignment margin of 0.035 are initial engineering values. The matcher uses the points to identify components and reads their order from the original contacts. It accepts reversed traversal of the same stroke. Close assignments or ambiguous geometry are recorded as uncertain. This component matcher does not grade shape, start or end position, direction, speed, pressure, or timing.

A substantial extra stroke can fail the count when all required components are still independently identifiable. A clearly missing i/j dot can fail the count. A raw count mismatch by itself does not fail an attempt. A single logical component has no order requirement. In the table, **Count + order** allows both confirmed failures to affect results, **Count** allows only count failures, and **Advisory** records the demo sequence without adding a rejection. These statuses apply to the new PP2 check. Any pre-existing checks still apply.

Final success requires the existing recognition, formation and guideline verdict plus no confirmed PP2 stroke failure. Feedback priority is blank, existing recognition/formation failure, guidelines, then stroke count or order. English and Sinhala corrections use the existing result screen and speech service. Four additional offline Sinhala recordings are bundled.

## Teaching references and confidence

The app demonstrations are the source for every listed sequence. The English gate is enabled for distinct components in A, E, F, H, f, i, j and t, and count alone for C, O, S, V, l, o, s and v. The selected conventions are app teaching conventions. For example, the lowercase stem-then-dot and stem-then-crossbar patterns are corroborated by [Reading Universe's letter formation guide](https://readinguniverse.org/skill-explainer/handwriting-spelling-typing/handwriting/how-to-teach-letter-formation). Joined A and V and the existing D variants are geometric alternatives, not claims that only those forms are valid. D and T remain advisory.

Sinhala count is enabled for the existing continuous teaching paths අ, ක, ග and ෂ, which have dedicated repository regression checks. [Sri Lanka's Grade 1 e-Thaksalawa resources](https://e-thaksalawa.moe.gov.lk/content/sinhala/sg01_newref_1st_t/index.html) and the [NIE Grade 2 teacher guide](https://nie.lk/pdffiles/tg/Gr2_Tim%20Primary2017.pdf#page=52) provide instructional context. They were not sufficient to verify every physical pen lift and sequence against the current app. The ruled reference sheets establish placement only. Sinhala multi-stroke order and the other provisional rules remain advisory pending review with a Sinhala educator.

## Per-character rules

Each row lists the canonical physical and logical count. The sequence is the 1-based demonstration index, in order. Parentheses indicate components drawn with one contact. Brief, matched fragments may increase the observed physical count without increasing the logical count. Rows without an explicit alternative use the canonical sequence with the same interruption tolerance.

| Category | Character | Unicode | Physical / logical | Taught sequence | Explicit alternatives (physical count) | PP2 enforcement |
|---|---|---|---|---|---|---|
| Uppercase | A | U+0041 | 3 / 3 | 1, 2, 3 | (1+2), 3 (2) | Count + order |
| Uppercase | B | U+0042 | 3 / 3 | 1, 2, 3 | — | Advisory |
| Uppercase | C | U+0043 | 1 / 1 | 1 | — | Count |
| Uppercase | D | U+0044 | 2 / 2 | 1, 2 | 2, 1 (2); (1+2) (1) | Advisory |
| Uppercase | E | U+0045 | 4 / 4 | 1, 2, 3, 4 | — | Count + order |
| Uppercase | F | U+0046 | 3 / 3 | 1, 2, 3 | — | Count + order |
| Uppercase | G | U+0047 | 2 / 2 | 1, 2 | — | Advisory |
| Uppercase | H | U+0048 | 3 / 3 | 1, 2, 3 | — | Count + order |
| Uppercase | I | U+0049 | 3 / 3 | 1, 2, 3 | — | Advisory |
| Uppercase | J | U+004A | 2 / 2 | 1, 2 | — | Advisory |
| Uppercase | K | U+004B | 3 / 3 | 1, 2, 3 | — | Advisory |
| Uppercase | L | U+004C | 1 / 1 | 1 | — | Advisory |
| Uppercase | M | U+004D | 4 / 4 | 1, 2, 3, 4 | — | Advisory |
| Uppercase | N | U+004E | 3 / 3 | 1, 2, 3 | — | Advisory |
| Uppercase | O | U+004F | 1 / 1 | 1 | — | Count |
| Uppercase | P | U+0050 | 2 / 2 | 1, 2 | — | Advisory |
| Uppercase | Q | U+0051 | 2 / 2 | 1, 2 | — | Advisory |
| Uppercase | R | U+0052 | 3 / 3 | 1, 2, 3 | — | Advisory |
| Uppercase | S | U+0053 | 1 / 1 | 1 | — | Count |
| Uppercase | T | U+0054 | 2 / 2 | 1, 2 | 2, 1 (2) | Advisory |
| Uppercase | U | U+0055 | 1 / 1 | 1 | — | Advisory |
| Uppercase | V | U+0056 | 2 / 2 | 1, 2 | (1+2) (1) | Count |
| Uppercase | W | U+0057 | 1 / 1 | 1 | — | Advisory |
| Uppercase | X | U+0058 | 2 / 2 | 1, 2 | — | Advisory |
| Uppercase | Y | U+0059 | 3 / 3 | 1, 2, 3 | — | Advisory |
| Uppercase | Z | U+005A | 1 / 1 | 1 | — | Advisory |
| Lowercase | a | U+0061 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | b | U+0062 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | c | U+0063 | 1 / 1 | 1 | — | Advisory |
| Lowercase | d | U+0064 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | e | U+0065 | 1 / 1 | 1 | — | Advisory |
| Lowercase | f | U+0066 | 2 / 2 | 1, 2 | — | Count + order |
| Lowercase | g | U+0067 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | h | U+0068 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | i | U+0069 | 2 / 2 | 1, 2 | — | Count + order |
| Lowercase | j | U+006A | 2 / 2 | 1, 2 | — | Count + order |
| Lowercase | k | U+006B | 3 / 3 | 1, 2, 3 | — | Advisory |
| Lowercase | l | U+006C | 1 / 1 | 1 | — | Count |
| Lowercase | m | U+006D | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | n | U+006E | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | o | U+006F | 1 / 1 | 1 | — | Count |
| Lowercase | p | U+0070 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | q | U+0071 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | r | U+0072 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | s | U+0073 | 1 / 1 | 1 | — | Count |
| Lowercase | t | U+0074 | 2 / 2 | 1, 2 | — | Count + order |
| Lowercase | u | U+0075 | 1 / 1 | 1 | — | Advisory |
| Lowercase | v | U+0076 | 1 / 1 | 1 | — | Count |
| Lowercase | w | U+0077 | 1 / 1 | 1 | — | Advisory |
| Lowercase | x | U+0078 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | y | U+0079 | 2 / 2 | 1, 2 | — | Advisory |
| Lowercase | z | U+007A | 1 / 1 | 1 | — | Advisory |
| Sinhala | අ | U+0D85 | 1 / 1 | 1 | — | Count |
| Sinhala | ආ | U+0D86 | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ඇ | U+0D87 | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ඈ | U+0D88 | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ඉ | U+0D89 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ඊ | U+0D8A | 3 / 3 | 1, 2, 3 | — | Advisory |
| Sinhala | උ | U+0D8B | 1 / 1 | 1 | — | Advisory |
| Sinhala | ඌ | U+0D8C | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | එ | U+0D91 | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ඒ | U+0D92 | 3 / 3 | 1, 2, 3 | — | Advisory |
| Sinhala | ඔ | U+0D94 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ඕ | U+0D95 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ක | U+0D9A | 1 / 1 | 1 | — | Count |
| Sinhala | ග | U+0D9C | 1 / 1 | 1 | — | Count |
| Sinhala | ච | U+0DA0 | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ජ | U+0DA2 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ට | U+0DA7 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ඩ | U+0DA9 | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ණ | U+0DAB | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ත | U+0DAD | 1 / 1 | 1 | — | Advisory |
| Sinhala | ථ | U+0DAE | 1 / 1 | 1 | — | Advisory |
| Sinhala | ද | U+0DAF | 1 / 1 | 1 | — | Advisory |
| Sinhala | ධ | U+0DB0 | 1 / 1 | 1 | — | Advisory |
| Sinhala | න | U+0DB1 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ප | U+0DB4 | 1 / 1 | 1 | — | Advisory |
| Sinhala | බ | U+0DB6 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ම | U+0DB8 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ය | U+0DBA | 1 / 1 | 1 | — | Advisory |
| Sinhala | ර | U+0DBB | 1 / 1 | 1 | — | Advisory |
| Sinhala | ල | U+0DBD | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | ව | U+0DC0 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ශ | U+0DC1 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ෂ | U+0DC2 | 1 / 1 | 1 | — | Count |
| Sinhala | ස | U+0DC3 | 2 / 2 | 1, 2 | — | Advisory |
| Sinhala | හ | U+0DC4 | 1 / 1 | 1 | — | Advisory |
| Sinhala | ළ | U+0DC5 | 1 / 1 | 1 | — | Advisory |

## Evaluation procedure

The synthetic test suite checks all 88 demonstrations at two canvas sizes and sampling densities. It repeats the same paths with traversal reversed, permutes the active teaching orders, and checks detached dots, joined and interrupted components, significant extra marks and uncertain results. Submit tests isolate placement and stroke order with a fixed classifier result. Existing tests cover identity, formation, mirroring, image preparation and navigation.

For human evaluation, have children and educators produce and independently label aligned, misordered, incomplete, extra-stroke and natural-variation attempts. Include both written directions and normal pen lifts. Record count and order independently, excluding single-component order as not applicable and listing uncertain/advisory cases separately. Compare the prior and new results on the same attempts. Report per-character and per-language true acceptance, true rejection, false positives, false negatives and uncertainty with denominators. Collect data only through an approved research process. No labelled child dataset was available in this implementation, so there are no human error-rate estimates.

On Android, write A with the diagonals first, then repeat the same shape with the crossbar first. Submit both. Repeat with i/j dot order, one continuous and one interrupted Sinhala ක, and the remaining profiles listed above. Check that placement failure takes priority when shifted, and replay the demonstration from the existing previous screen if needed. Use the existing HANDWRITING_DEBUG flag to inspect the detected components and the first corrective reason.
