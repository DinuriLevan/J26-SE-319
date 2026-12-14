# Sinhala candidate evaluation

**Keep the installed model pending explicit approval and independent handwriting validation.** The candidate performed better on reconstructed examples. No raw device gestures or independent writer cohort were available.

## Dataset and protocol

The local legacy split contains 543 of 550 test files verbatim in its training folders. This makes the earlier local 88.18% result unsuitable for estimating new-writer accuracy. The original Colab split could not be verified.

From 5,619 processed files we excluded 2,324 duplicates, 10 cross-label conflicts and one nearly blank sample without changing any source. We grouped equal pixel hashes and 32×32 foregrounds with cosine similarity above 0.99. This cannot detect all near duplicates or confirm every label. Conflicts include ත/න, ච/ඩ, ඇ/ඈ and අ/ආ. No writer IDs were verified. The class-stratified split after grouping gives 2,298 training, 494 validation and 492 test images. 488 test images occur in the legacy training folder. The test set is held out from the candidate only. See counts.csv, manifest.csv and exclusions.csv.

Seed 42, 72 draws per class each epoch, rotations up to 9 degrees, translations up to 8 pixels, scale and proportion variation, erosion and dilation. No training flips. No original device samples were available for training. The best validation-loss checkpoint was epoch 40 of 45 with 92.31% validation accuracy. Early stopping and plateau learning-rate reduction were enabled. History CSV epochs are zero-based.

## Same 492 test images

| Metric | Installed | Candidate |
|---|---:|---:|
| Top-1 | 82.11% | 92.07% |
| Macro precision | 83.31% | 92.58% |
| Macro recall | 80.85% | 91.81% |
| Macro F1 | 80.71% | 91.93% |
| Correct and above threshold | 297 | 433 |
| Wrong and above threshold | 13 | 14 |
| False rejection rate | 39.63% | 11.99% |
| Wrong-target false positive rate | 0.0755% | 0.0813% |
| Median Python invoke, two threads | 2.21 ms | 1.91 ms |
| TFLite bytes | 3,835,124 | 1,968,720 |

Top-1 and macro metrics use raw class decisions. The last two rates use the unchanged 70% cutoff. False rejection counts wrong or low-confidence predictions per correct prompt. Wrong-target rates divide high-confidence wrong predictions by 492 × 35 alternative prompts. These are classifier measures without stroke checks. Each classification CSV reports recall as per-character accuracy. Confusion matrix rows are true classes and columns are predictions, indexed by the unchanged label file starting at zero.

Both models use float32 [1,224,224,3] black ink on white, raw RGB 0–255 and float32 [1,36] probabilities. The candidate converts pixels to ink strength inside the graph. All 492 Keras and TFLite top predictions agree. Maximum absolute probability difference was 0.00000155.

## Android emulator 5554

| Accepted through the full scoring rules | Installed | Candidate |
|---|---:|---:|
| Demo paths | 20/36 | 34/36 |
| First trace set | 7/19 | 17/19 |
| New trace set | 3/11 | 11/11 |
| Mirrored demonstrations | 9/36 | 5/36 |
| Same zigzag against all targets | 0/36 | 0/36 |

The traces approximate screenshot centre lines. No manual child or real-device testing was performed. This automated comparison used Flutter rendering, the classifier, formation checks and the same-label thin-ink retry. The candidate was loaded only by the integration test via adb reverse. Median first classifier call across demo samples was about 15.4 ms installed and 9.2 ms candidate, excluding rendering and retries, with cold load included in the sample set. See android.csv.

Remaining candidate failures include earlier ඇ at 68.57%, එ predicted as ථ at 99.996%, demo න at 60.19% and demo බ predicted as ධ at 70.94%. Mirrored ඉ ඕ ග ජ ප passed. Orientation can be ambiguous. On the separate Python stress inputs the candidate retained the original class above threshold for 59/492 mirrors and 1/36 partial paths. On 108 random scribbles it emitted 49 confident classifications, none matching the assigned prompt. Keep geometry checks. Collect actual consented touch samples from unseen writers before deployment.

## Reproduction

Use Python 3.11 with TensorFlow 2.15.1, NumPy 1.26.4, OpenCV headless 4.10.0.84, scikit-learn 1.5.2 and matplotlib 3.9.4. From app in PowerShell, set an empty replay directory and run the following. Training regenerates candidate artifacts only.

```powershell
$env:SINHALA_REPLAY_DIR = "$env:TEMP/si-replay"
flutter test test/features/handwriting/export_sinhala_samples_test.dart
python ../ml/handwriting/scripts/train_sinhala_candidate.py audit
python ../ml/handwriting/scripts/train_sinhala_candidate.py train evaluate
```

For emulator comparison serve only the candidate TFLite file on localhost port 8765, run adb reverse tcp:8765 tcp:8765 and run `flutter test integration_test/sinhala_candidate_test.dart -d emulator-5554 --dart-define=COMPARE_SINHALA=true`. Capture COMPARE lines for android.csv. Remove the temporary reverse mapping afterward. No model replacement is part of this test.
