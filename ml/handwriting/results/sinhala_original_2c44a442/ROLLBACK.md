# Sinhala production snapshot

This folder preserves the original Sinhala model and matching labels. The candidate model is currently installed at `app/assets/models/handwriting/sinhala_model.tflite` (SHA-256 `772D9B607796BCFBA6E57D6F19B6A228312697B8190F722588EFCEE11D8F4CFA`); the labels remain byte-identical. The Dart files record the preprocessing configuration at backup time, including the 9 px primary render and the 6 px same-class retry.

To roll back a future model swap, run from the repository root in PowerShell after preserving the newer files. These commands verify the backup before copying. They leave the Dart source and all English files untouched.

```powershell
$source = 'ml/handwriting/results/sinhala_original_2c44a442'
$destination = 'app/assets/models/handwriting'
if ((Get-FileHash "$source/sinhala_model.tflite").Hash -ne '2C44A442957CCA83E674B6B9D1239D5DA59A0CC82D555522AF19D2CA19E7183B') { throw 'Check backup model' }
if ((Get-FileHash "$source/sinhala_labels.txt").Hash -ne '81A1D5B97222EE5FEA180A923D6FAA8BC4703D530F6479AEB1F7B0D2D23F623F') { throw 'Check backup labels' }
Copy-Item -LiteralPath "$source/sinhala_model.tflite","$source/sinhala_labels.txt" -Destination $destination -Force
Set-Location app
flutter clean
flutter pub get
flutter test test/features/handwriting
flutter run -d emulator-5554
```

If rendering has changed since this snapshot, compare the three saved `*.dart.txt` files with their counterparts in `app/lib/features/handwriting/services/`. The text extension preserves the original source while keeping the snapshots out of Dart analysis. Avoid overwriting shared English code.
