# PP2 handwriting stroke count and order rules

This document records application-defined teaching requirements supplied for AkuRin. It does not claim official status or independent educational standards.

The practice pad preserves pointer contacts and their order. A cancelled contact is discarded. A stationary tap is retained for lowercase i and j dots. Consecutive fragments may represent one logical component only when their endpoints connect within the existing component matcher tolerance. A substantial extra mark is not merged away.

## Implementation status

| Category | Count assessment | Order assessment |
|---|---:|---:|
| English uppercase | 26/26 | 26/26 |
| English lowercase | 26/26 | 26/26 |
| Sinhala vowels | 12/12 | 12/12 |
| Sinhala consonants | 24/24 | 24/24 |

All 88 supported characters have active count assessment. Single-logical-stroke characters have an explicit trivially-satisfied order policy. Multi-logical-stroke characters use component identification followed by chronological sequence matching.

## English uppercase

| Character | Preferred | Alternative physical counts | Sequence |
|---|---:|---|---|
| A | 3 | 2 | left diagonal -> right diagonal -> crossbar |
| B | 3 | 2 | vertical stem -> upper bowl -> lower bowl |
| C | 1 | — | continuous open curve |
| D | 2 | 1 | vertical stem -> right curve |
| E | 4 | — | vertical stem -> top -> middle -> bottom |
| F | 3 | — | vertical stem -> top -> middle |
| G | 2 | 1 | open curve -> inner bar |
| H | 3 | — | left stem -> right stem -> crossbar |
| I | 3 | 1 plain I | vertical stem -> top -> bottom |
| J | 2 | 1 without top bar | top bar -> hooked stem |
| K | 3 | 2 | vertical stem -> upper diagonal -> lower diagonal |
| L | 2 | 1 | vertical stem -> bottom bar |
| M | 4 | 1-3 | left stem -> inner left diagonal -> inner right diagonal -> right stem |
| N | 3 | 1-2 | left stem -> diagonal -> right stem |
| O | 1 | — | closed oval |
| P | 2 | 1 | vertical stem -> upper bowl |
| Q | 2 | — | closed oval -> tail |
| R | 3 | 1-2 | vertical stem -> upper bowl -> diagonal leg |
| S | 1 | — | continuous S curve |
| T | 2 | — | top bar -> vertical stem |
| U | 1 | — | continuous U curve |
| V | 1 | 2 | connected diagonal pair |
| W | 1 | 2-4 | four connected diagonals |
| X | 2 | — | first diagonal -> crossing diagonal |
| Y | 3 | 2 | upper-left branch -> upper-right branch -> lower stem |
| Z | 1 | 2-3 | top bar -> diagonal -> bottom bar continuously |

## English lowercase

| Character | Preferred | Alternative physical counts | Sequence |
|---|---:|---|---|
| a | 1 | 2 | oval body -> right stem continuously |
| b | 1 | 2 | tall stem -> lower bowl |
| c | 1 | — | open curve |
| d | 1 | 2 | oval body -> tall right stem |
| e | 1 | — | inner horizontal movement -> open curve |
| f | 2 | — | hooked stem -> crossbar |
| g | 1 | 2 | oval body -> descending hook |
| h | 1 | 2 | tall stem -> rounded hump |
| i | 2 | — | short stem -> dot |
| j | 2 | — | descending hooked stem -> dot |
| k | 3 | 2 | tall stem -> upper diagonal -> lower diagonal |
| l | 1 | — | tall stem |
| m | 1 | 2-3 | stem -> first hump -> second hump |
| n | 1 | 2 | stem -> hump |
| o | 1 | — | closed oval |
| p | 1 | 2 | descending stem -> upper bowl |
| q | 1 | 2 | oval body -> descending stem |
| r | 1 | 2 | stem -> small shoulder |
| s | 1 | — | continuous S curve |
| t | 2 | — | tall stem -> crossbar |
| u | 1 | 2 | rounded body -> right stem |
| v | 1 | 2 | connected diagonal pair |
| w | 1 | 2-4 | four connected diagonals |
| x | 2 | — | first diagonal -> crossing diagonal |
| y | 2 | 1 compatible | short diagonal -> long descending diagonal |
| z | 1 | 2-3 | top bar -> diagonal -> bottom bar continuously |

## Sinhala vowels

| Character | Preferred | Alternative physical counts | Sequence |
|---|---:|---|---|
| අ | 1 | — | continuous stroke |
| ආ | 2 | — | stroke 1 -> stroke 2 |
| ඇ | 2 | — | stroke 1 -> stroke 2 |
| ඈ | 2 | — | stroke 1 -> stroke 2 |
| ඉ | 1 | — | continuous stroke |
| ඊ | 3 | — | stroke 1 -> stroke 2 -> stroke 3 |
| උ | 1 | — | continuous stroke |
| ඌ | 2 | — | stroke 1 -> stroke 2 |
| එ | 2 | — | stroke 1 -> stroke 2 |
| ඒ | 3 | — | stroke 1 -> stroke 2 -> stroke 3 |
| ඔ | 1 | — | continuous stroke |
| ඕ | 1 | 2 | continuous stroke or legitimate two-component template |

## Sinhala consonants

| Character | Preferred | Alternative physical counts | Sequence |
|---|---:|---|---|
| ක | 1 | — | continuous stroke |
| ග | 1 | — | continuous stroke |
| ච | 2 | — | stroke 1 -> stroke 2 |
| ජ | 1 | — | continuous stroke |
| ට | 1 | — | continuous stroke |
| ඩ | 2 | — | stroke 1 -> stroke 2 |
| ණ | 2 | — | stroke 1 -> stroke 2 |
| ත | 1 | — | continuous stroke |
| ථ | 1 | — | continuous stroke |
| ද | 1 | — | continuous stroke |
| ධ | 1 | — | continuous stroke |
| න | 1 | — | continuous stroke |
| ප | 1 | — | continuous stroke |
| බ | 1 | — | continuous stroke |
| ම | 1 | — | continuous stroke |
| ය | 1 | — | continuous stroke |
| ර | 1 | — | continuous stroke |
| ල | 2 | — | stroke 1 -> stroke 2 |
| ව | 1 | — | continuous stroke |
| ශ | 1 | — | continuous stroke |
| ෂ | 1 | 2 | continuous stroke or legitimate two-component template |
| ස | 2 | — | stroke 1 -> stroke 2 |
| හ | 1 | — | continuous stroke |
| ළ | 1 | — | continuous stroke |

## Matching and final success

The matcher uses normalized stroke position, relative length, bounding extent and point-cloud similarity. It does not grade direction, pressure, speed or smoothness. Traversed direction is not an order failure.

Physical strokes are pointer contacts. Logical strokes are meaningful components. Brief fingertip lifts may join to one logical component when the connected fragments match the reference. Unrelated extra marks remain extra strokes.

For a submitted attempt:

1. Existing recognition, formation, mirroring/orientation and guideline verdicts must pass.
2. A confirmed incorrect count must fail.
3. A confirmed incorrect order must fail.
4. An ambiguous component match remains uncertain and does not fabricate a passing or failing stroke verdict.

Stroke count or order never overrides a previously confirmed recognition, formation or guideline failure.

## Demonstration verification

The existing character stroke repository supplies component geometry and demonstration sequences. The 88-rule coverage test verifies registration and preferred counts; synthetic demonstration tests verify pass, reversed-traversal and reordered sequence behavior.

No independent child handwriting dataset was used. Count-only/advisory permanent rules are not used for supported characters. Individual ambiguous matches remain uncertain pending evidence.

Known demonstration conflict:

- `L` (uppercase) is supplied by the updated rule table with preferred physical count 2 and alternative count 1, but the existing repository currently exposes one StrokeDefinition for L. The implementation preserves both counts and treats the repository one-contact form as an ambiguous/legitimate alternative until the demonstration is split or approved with separate vertical and bottom components.
