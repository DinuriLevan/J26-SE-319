# Sinhala replacement decision

**Keep production unchanged.** The candidate has much better replay recall but fails the requested rejection and independent real-world validation requirements. No model or label files were changed. See ../sinhala_original_2c44a442/ROLLBACK.md for the verified backup.

## Android emulator 5554

The five paths are hand reconstructions of screenshot centre lines. Actual finger timing, pen lifts and touch coordinates are unavailable. Tests used the real classifier, drawing canvas and Submit at 40% and 80% of the canvas's shortest side. These simulated gestures are separate from the direct path tests in qualification.csv. Both sizes gave the same decisions for every letter. Values below are confidence on direct paths.

| Target | Original prediction | Candidate prediction | Original canvas passes | Candidate canvas passes |
|---|---|---|---:|---:|
| ඔ | ඔ 71.12% | ඔ 99.88% | 2/2 | 2/2 |
| ක | ත 33.29% | ක 99.97% | 0/2 | 2/2 |
| ඩ | එ 50.46% | ඩ 99.93% | 0/2 | 2/2 |
| ශ | ශ 39.38% | ශ 99.84% | 0/2 | 2/2 |
| හ | ෂ 56.48% | හ 98.18% | 0/2 | 2/2 |

The reported ඔ failure did not reproduce on the original. Remaining direct path results below use the app's 70% gate and formation checks. Fixed-width probes disable the secondary read.

| Accepted samples | Original | Candidate |
|---|---:|---:|
| All 35 screenshot approximations | 11 | 33 |
| 36 demo paths at 6 px | 21 | 32 |
| 36 demo paths at 9 px with standard retry | 20 | 34 |
| 36 demo paths at 12 px | 18 | 31 |
| 36 mirrored paths | 9 | 5 |
| 36 incomplete paths | 0 | 0 |
| 36 random and 36 regular scribbles | 0 | 0 |
| False accepts among 1,260 wrong prompts for 36 demo paths | 6 | 1 |

For each demo there are 35 alternative targets. Only the CNN's predicted label can satisfy equality. Each high-confidence wrong class was checked against its own formation reference. The candidate accepted බ as ධ. Mirrored ඉ ඕ ග ජ ප were accepted. The standard demonstration for න fell below threshold. The earlier එ trace was misread as ථ and ඇ fell below threshold.

## Limits of the dataset

See REPORT.md and the two classification CSV files for all 36 classes. On the 492 candidate-held-out images, accuracy was 82.11% versus 92.07%. False negatives were 39.63% versus 11.99% at the 70% cutoff. Wrong-prompt false positives were 13 versus 14 out of 17,220. No stroke data was available for these images.

Only four of those 492 images have pixel hashes absent from both legacy training and validation folders. Both classifiers got 1/4 top labels right. Original and candidate predictions were ක → ක/ක, ච → ඔ/ඩ, ත → ප/න and න → ග/ත. These four images are insufficient to establish performance for independent writers. No independently recorded canvas dataset was available. A new writer-held-out set and stronger checks on the observed wrong and mirrored cases are needed before rollout.

The comparison loaded the candidate exclusively through the test asset bundle over adb reverse. The original Flutter asset SHA-256 still starts with 2C44A442. The candidate starts with 772D9B60. Both graphs take [1,224,224,3] float32 RGB 0–255 black on white and emit [1,36] float32 probabilities. The UTF-8 label files match byte for byte. ඪ remains unavailable.
