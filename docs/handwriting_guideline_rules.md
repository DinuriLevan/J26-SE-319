# Reference-based handwriting placement

The Submit flow sends captured strokes through the existing image preprocessor, CNN and formation validator. A separate placement check reads the same original coordinates and canvas size as the painter. Success requires the existing recognition and formation verdict and a passing placement verdict. Pending profiles preserve the existing verdict. Writing lines never enter the CNN image.

The English sheet is counted by ruled row and letter pair. Its full-height capitals and lowercase body, ascender, descender and dot patterns map to the existing app lines. The Sinhala sheet is counted by ruled row and glyph position, including glyphs the app does not offer. Its upper and lower lines define the body band. Hooks, loops and tails can extend beyond it. The photographs support these placement patterns qualitatively. The numerical ranges below are initial digital tolerances, without independent educator or child handwriting calibration.

Normalized body top is 0 and baseline or lower line is 1. In lowercase the actual ascender and descender lines are -1 and 2. Measurements use the 1.5th and 98.5th ink length percentiles, with at least 43% of measured ink within -0.10 to 1.10. Minimum height is 66% of the nominal profile span. Maximum height is that span plus the two tolerances. A required extension also needs at least 4% of ink past the corresponding tolerance boundary (−0.06 or 1.06). A compact detached dot above the stem is assessed separately. These checks use stroke geometry as captured, independent of traversal order. The app’s formation check remains responsible for character shape and orientation.

| Profile | Expected top ± tolerance | Expected bottom ± tolerance | Required extension beyond body |
|---|---:|---:|---|
| Capital / Body | 0 ± .23 | 1 ± .22 | — |
| Rounded | 0 ± .26 | 1 ± .25 | — |
| Q | 0 ± .23 | 1.10 ± .32 | Optional tail beyond baseline |
| Ascender | −.83 ± .34 | 1 ± .22 | Upper .36 |
| Descender | 0 ± .23 | 1.78 ± .46 | Lower .26 |
| f | −.78 ± .42 | 1.12 ± .31 | Upper .28, minor lower extension permitted |
| i | 0 ± .23 | 1 ± .22 | Detached dot above stem |
| j | 0 ± .23 | 1.78 ± .46 | Detached dot and lower .26 |
| t | −.54 ± .44 | 1 ± .22 | Upper .15 |
| Sinhala upper | −.42 ± .35 | 1 ± .22 | Upper .11 |
| Sinhala lower | 0 ± .23 | 1.55 ± .38 | Lower .15 |
| Sinhala both | −.42 ± .35 | 1.55 ± .38 | Upper .11 and lower .15 |
| Review | — | — | Placement is not enforced |

## English sheet

Both letters in a pair share a row and pair number. All profiles are based on the visible sheet, with digital values awaiting calibration.

| Letter | Unicode | Row / pair | Profile |
|---|---|---|---|
| A | U+0041 | 1 / 1 | Capital |
| B | U+0042 | 1 / 2 | Capital |
| C | U+0043 | 1 / 3 | Rounded |
| D | U+0044 | 1 / 4 | Capital |
| E | U+0045 | 2 / 1 | Capital |
| F | U+0046 | 2 / 2 | Capital |
| G | U+0047 | 2 / 3 | Rounded |
| H | U+0048 | 2 / 4 | Capital |
| I | U+0049 | 3 / 1 | Capital |
| J | U+004A | 3 / 2 | Rounded |
| K | U+004B | 3 / 3 | Capital |
| L | U+004C | 3 / 4 | Capital |
| M | U+004D | 4 / 1 | Capital |
| N | U+004E | 4 / 2 | Capital |
| O | U+004F | 4 / 3 | Rounded |
| P | U+0050 | 4 / 4 | Capital |
| Q | U+0051 | 5 / 1 | Q |
| R | U+0052 | 5 / 2 | Capital |
| S | U+0053 | 5 / 3 | Rounded |
| T | U+0054 | 5 / 4 | Capital |
| U | U+0055 | 6 / 1 | Rounded |
| V | U+0056 | 6 / 2 | Capital |
| W | U+0057 | 6 / 3 | Capital |
| X | U+0058 | 6 / 4 | Capital |
| Y | U+0059 | 7 / 1 | Capital |
| Z | U+005A | 7 / 2 | Capital |
| a | U+0061 | 1 / 1 | Rounded |
| b | U+0062 | 1 / 2 | Ascender |
| c | U+0063 | 1 / 3 | Rounded |
| d | U+0064 | 1 / 4 | Ascender |
| e | U+0065 | 2 / 1 | Rounded |
| f | U+0066 | 2 / 2 | f |
| g | U+0067 | 2 / 3 | Descender |
| h | U+0068 | 2 / 4 | Ascender |
| i | U+0069 | 3 / 1 | i |
| j | U+006A | 3 / 2 | j |
| k | U+006B | 3 / 3 | Ascender |
| l | U+006C | 3 / 4 | Ascender |
| m | U+006D | 4 / 1 | Body |
| n | U+006E | 4 / 2 | Body |
| o | U+006F | 4 / 3 | Rounded |
| p | U+0070 | 4 / 4 | Descender |
| q | U+0071 | 5 / 1 | Descender |
| r | U+0072 | 5 / 2 | Body |
| s | U+0073 | 5 / 3 | Rounded |
| t | U+0074 | 5 / 4 | t |
| u | U+0075 | 6 / 1 | Rounded |
| v | U+0076 | 6 / 2 | Body |
| w | U+0077 | 6 / 3 | Body |
| x | U+0078 | 6 / 4 | Body |
| y | U+0079 | 7 / 1 | Descender |
| z | U+007A | 7 / 2 | Body |

## Sinhala Grade 2 sheet

The row and glyph locations below are visual readings of the supplied scan. Profiles are provisional. The placement of ණ is unclear in the scan, so its profile is recorded for review and has no effect on correctness. Unsupported characters remain outside practice.

| Letter | Unicode | Row / glyph | Profile |
|---|---|---|---|
| අ | U+0D85 | 1 / 1 | Sinhala lower |
| ආ | U+0D86 | 1 / 2 | Sinhala lower |
| ඇ | U+0D87 | 1 / 3 | Sinhala lower |
| ඈ | U+0D88 | 1 / 4 | Sinhala lower |
| ඉ | U+0D89 | 1 / 5 | Sinhala lower |
| ඊ | U+0D8A | 1 / 6 | Sinhala both |
| උ | U+0D8B | 1 / 7 | Sinhala lower |
| ඌ | U+0D8C | 1 / 8 | Sinhala lower |
| එ | U+0D91 | 2 / 3 | Sinhala upper |
| ඒ | U+0D92 | 2 / 4 | Sinhala upper |
| ඔ | U+0D94 | 2 / 6 | Sinhala upper |
| ඕ | U+0D95 | 2 / 7 | Sinhala upper |
| ක | U+0D9A | 4 / 1 | Body |
| ග | U+0D9C | 4 / 3 | Body |
| ච | U+0DA0 | 5 / 1 | Sinhala upper |
| ජ | U+0DA2 | 5 / 3 | Sinhala upper |
| ට | U+0DA7 | 6 / 1 | Sinhala upper |
| ඩ | U+0DA9 | 6 / 3 | Sinhala upper |
| ණ | U+0DAB | 6 / 5 | Review |
| ත | U+0DAD | 7 / 1 | Body |
| ථ | U+0DAE | 7 / 2 | Sinhala upper |
| ද | U+0DAF | 7 / 3 | Sinhala lower |
| ධ | U+0DB0 | 7 / 4 | Sinhala upper |
| න | U+0DB1 | 7 / 5 | Body |
| ප | U+0DB4 | 8 / 1 | Body |
| බ | U+0DB6 | 8 / 3 | Sinhala upper |
| ම | U+0DB8 | 8 / 5 | Body |
| ය | U+0DBA | 9 / 1 | Body |
| ර | U+0DBB | 9 / 2 | Sinhala upper |
| ල | U+0DBD | 9 / 3 | Sinhala lower |
| ව | U+0DC0 | 9 / 4 | Sinhala upper |
| ශ | U+0DC1 | 10 / 1 | Body |
| ෂ | U+0DC2 | 10 / 2 | Body |
| ස | U+0DC3 | 10 / 3 | Body |
| හ | U+0DC4 | 10 / 4 | Body |
| ළ | U+0DC5 | 10 / 5 | Sinhala lower |

## Verification

On the practice screen, submit a recognized A from the top line to the baseline. Draw the same A shifted up, then down, and submit each attempt. Move its feet slightly off the baseline to check the tolerance. Repeat with lowercase i and j, an ascender such as b, a descender such as p, and Sinhala ක, ට, ද and ඊ for each extension profile. Submit a mirrored letter with correct placement to verify that existing formation checks still take priority. Use the existing handwriting debug flag to inspect the model outcome, canvas bounds, measured positions, expected ranges, and rejection reason. Compare results against independently labelled child handwriting before treating these provisional thresholds as validated.
