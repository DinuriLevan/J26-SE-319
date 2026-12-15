# Android dashboard captures

Captured from the actual Flutter dashboard rendered on emulator-5554 (Android 16 / API 36), using the integration test's isolated in-memory database. These are real rendered screenshots with deterministic test assessments, not real learner reports or UI mockups. No demonstration records are added to production storage.

- overview.png: header, single-row category selector, date control, lifetime journey and metric grid.
- empty.png and one-attempt.png: no-history and first-practice states.
- lowercase.png and sinhala.png: category-specific metrics and completion totals.
- activity.png: seven-column, two-row calendar and actual weekday alignment.
- skills.png: all six skill indicators with evaluated-attempt counts.
- practice.png: difficult-letter recommendation and parent guidance.
- chart.png: bounded percentage chart, observed dates and secondary cards.
- letters.png: expanded status grid (the full 88-letter grid remains scrollable).
- technical.png: expandable secondary analytics and technical section.

Reproduce with:

```powershell
cd app
flutter test integration_test/handwriting_parent_dashboard_test.dart -d emulator-5554 --dart-define=DASHBOARD_CAPTURE=true
```

The optional capture flag writes PNG files in the debug app's documents directory and pauses briefly for `adb exec-out run-as com.akurin.akurin cat` extraction. Normal test runs do not pause or create screenshots. The production app has no screenshot or fixture-data behavior.

The shared parent tab navigation is preserved in source; this test hosts the real handwriting section in an isolated Scaffold. Native share-target completion, physical-device testing and a private learner-history walkthrough were not performed. The older dashboard appearance is documented by the user-provided reference screenshots; no new before screenshot was captured.
