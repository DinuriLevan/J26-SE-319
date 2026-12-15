# Handwriting parent dashboard

The handwriting tab reuses ParentDashboardScreen, the active local child profile, Riverpod and the shared Drift pendingActivityResults table. No database migration is needed. The production dashboard has no demonstration data.

Each completed recognition submission creates a UUID before processing and writes one JSON payload after the existing final verdict. The submit guard prevents concurrent taps. The local transaction checks the UUID activity key before insertion. The shared sync service can upload this payload on its existing triggers. The dashboard reads the retained local rows, including synced rows. It currently reports history on this device. It does not fetch remote history.

The existing backend provides no authenticated parent ownership enforcement. This implementation adds no remote dashboard or export endpoint. The dashboard provider permits only the active local child ID and export checks it again before sharing. This is local profile isolation, not account-level parent authorization. Do not expose the generic backend results endpoint as an authorized parent reporting API without adding authentication and ownership checks.

## Metrics

Category totals are 26 uppercase, 26 lowercase and the existing 36 Sinhala learning characters. Case is significant. Completion is a distinct supported letter with at least one final correct attempt, over lifetime. No handwriting completion criterion existed previously. Date filters apply to submitted performance. Lifetime completion is labelled separately.

Final success rate is final correct attempts divided by all completed assessments in the period. Each skill includes only passed and failed evaluations. Uncertain, advisory/unverified, not recorded, not evaluated and single-stroke not-applicable order results are excluded. Downstream guideline and stroke results are unavailable when the previous checks fail. Formation shape is recorded only when evaluated separately. Target confidence, target rescues and unsupported scribble reasons are not inferred.

The 14-day activity strip uses local calendar days, no activity / 1–4 attempts / at least 5 attempts. Current streak includes today or ends yesterday. Longest streak uses consecutive local practice dates. Difficulty requires at least three attempts in the selected period and success below 70%, ordered by lowest success and then most attempts. Recommendations follow the primary recorded correction. Confusions represent recognition mismatches, never a claim that the child definitely wrote the predicted character.

Daily charts use actual observed days, without zero-filling days with no practice. A skill selector excludes ineligible evaluations. Tapping the chart selects an observation and exposes its date, measured percentage (or unavailable state), and detail action. Date buttons also open evaluation details. The chart compresses unobserved calendar days and uses daily rather than weekly aggregation; its label explicitly describes observed practice days. Straight segments and a subtle area fill stay within 0–100%.

## Dashboard presentation redesign

The existing HandwritingParentSection still owns filters, refresh, detail navigation and CSV sharing. HandwritingStats and HandwritingProgressStore are unchanged by the redesign. No example statistics are installed in the production dashboard.

handwriting_dashboard_widgets.dart contains scoped light/dark palette tokens and reusable cards, category selector, lifetime journey, responsive metric cards, activity calendar, skill rows and interactive chart. Fonts inherit the existing application theme (Lexend with Sinhala fallback). The shared parent navigation is unchanged.

The page uses a cool neutral background, white bordered cards, AkuRin blue accents, green success and restrained amber practice accents. The lifetime completion hero has a thick progress bar. Performance metrics are labelled with their selected date range; streaks and completion are explicitly lifetime. Metrics form two columns on phones and four on wider screens, with intrinsic heights rather than clipping fixed heights. Dashboard content is constrained on tablets. Large text can scroll the category selector horizontally.

Practice Activity is exactly seven columns by two rows. Each row's weekday labels derive from its actual dates. Intensity is unchanged: no attempts, 1–4, or at least 5. Today's cell is outlined. Tapping opens full-date attempts, correct count and success rate. The calendar always covers the last 14 local days in the selected category, independently of the performance date filter.

Secondary sections are collapsed initially. Letter tiles expose accessible character/status labels and retain the existing status precedence and detail source. Six skill rows show only evaluated rates, and missing evaluations say Not enough data yet. Loading uses neutral placeholders; error and empty states provide clear explanations. Export retains its existing privacy dialog, CSV schema and native share flow.

Existing issues observed, deliberately outside this visual change: the technical average confidence currently treats missing confidence as zero; some letter status decisions combine lifetime completion with period-filtered practice. These calculations have not been silently changed. The page still aggregates the full local history in memory.

## Storage and export

Rows include the UUID, UTC submission time, category, target, prediction, final result, skill statuses, primary correction, guideline reason, physical/logical counts, accepted counts, alternative indicator, top-1 confidence and rule version. No images or coordinate sequences are stored for this feature. Legacy payloads lacking target/category/time are omitted rather than assigned invented results. Missing historical skill values read as notRecorded.

CSV is UTF-8 with BOM, quoted fields and escaped quotes. Spreadsheet formula prefixes are neutralized. The current filtered, lifetime all-category, or filtered technical report is handed to the OS share sheet. Parents receive a privacy notice first. No broad storage permission is used. Save destinations depend on installed share targets. Cancelled and unavailable share results are not reported as success.

## Remaining limitations

There is no independent educational accuracy estimate from practice results. The app uses one local profile. Server ownership authorization and cross-device history require a separate authenticated backend integration. Saving an assessment is best effort if the local database fails, with debug diagnostics. The full dataset is loaded for aggregation, with incremental display of history. Very large histories will need database-side paging. The UI currently uses English parent labels with Unicode Sinhala characters. The existing selected-child/profile navigation is preserved.

## Verification

After the presentation redesign, `flutter test --no-pub --concurrency=2` reported 984 passes, one skipped optional test and four existing speech-feature failures. All handwriting tests passed, including 15 dashboard checks (four existing aggregate/storage/empty checks and eleven new presentation checks). The first unconstrained concurrent run was stopped after a resource-related database timeout while Android was installing; the complete lower-concurrency rerun passed that test.

New coverage includes 320/360/393/412/480/800dp layouts, expansion of secondary cards, 2x accessible text with dark mode, category/date filtering, calendar details, letter details, CSV export dialog, loading/error states, switching learners, and chart selection with missing evaluations. Existing analytics/CSV assertions remain in place. `flutter pub get` succeeded; formatting completed. Final `flutter analyze` reported only seven existing informational notices in the bundled TTS plugin and no dashboard diagnostics.

The four unrelated suite failures are `speech_test.dart` (mastered result praise), `ui_test.dart` (mastered celebration and spoken title/message), and `word_picture_test.dart` (result picture). They were not changed by this UI task. Native CSV share completion and a real private learner-history walkthrough are not established by widget tests. Device integration uses isolated test records through the existing storage API, never production demonstration data; it does not establish model accuracy or server authorization.

Android verification passed on emulator-5554, Android 16/API 36: one integration test, 52 seconds after build/install, exercising empty/one/multiple-attempt states, English lowercase and Sinhala filters, calendar, skills, practice recommendations, chart, technical expansion and letter-grid expansion. Eleven rendered PNGs were captured and inspected under `docs/screenshots/handwriting-dashboard/`. The test uses the production dashboard widget and storage API with an isolated database. The shared parent tab shell was not recreated or redesigned. Initial installation stalled and required a non-wiping emulator restart; a second build was interrupted while stopping Gradle. The successful final build used a temporary 1536MB Gradle heap limit, with no project configuration change.

Files changed for the redesign: `handwriting_parent_section.dart`, existing dashboard unit/widget test and Android integration test, and this document. New files: `handwriting_dashboard_widgets.dart`, `handwriting_dashboard_layout_test.dart`, and the screenshot directory/README. Existing practice recording, parent-tab integration and dependency changes already present in the working tree were preserved. No models, labels, preprocessing, thresholds, validation, voice feedback, schemas, APIs, analytics formulas or CSV generation were modified by the redesign.

After the integration run, the normal `lib/main.dart` app was rebuilt (67.9s), installed (3.1s) and launched on the same emulator. Its native startup screen was observed. This restoration is not a claim of a complete private learner navigation walkthrough. The verified dashboard views are the actual production widget rendered in the isolated Android test, documented alongside the screenshots.

Run flutter test test/features/handwriting/handwriting_parent_test.dart for the aggregate, learner isolation, deduplication, CSV and empty UI checks. Run the handwriting regression suite and flutter analyze. On a device, submit a real letter, open the parent dashboard Handwriting tab, choose each category/date, open a letter, inspect skill statuses and share a CSV. Older attempts made before assessment recording are not recoverable from screenshots.
