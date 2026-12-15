import 'dart:async';
import 'package:akurin/core/theme/app_theme.dart';
import 'package:akurin/features/handwriting/parent/handwriting_parent_section.dart';
import 'package:akurin/features/handwriting/parent/handwriting_dashboard_widgets.dart';
import 'package:akurin/features/handwriting/parent/handwriting_progress.dart';
import 'package:akurin/features/profile/providers/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

List<HandwritingAttempt> samples() => [
      for (var i = 0; i < 12; i++)
        HandwritingAttempt({
          'id': '$i',
          'timestamp': DateTime.now()
              .subtract(Duration(days: i))
              .toUtc()
              .toIso8601String(),
          'target': i < 4
              ? 'b'
              : i < 8
                  ? 'A'
                  : 'ක',
          'category': i < 4
              ? 'englishLowercase'
              : i < 8
                  ? 'englishUppercase'
                  : 'sinhala',
          'correct': i >= 4,
          'predicted': i < 4
              ? 'd'
              : i < 8
                  ? 'A'
                  : 'ක',
          'reason': i < 4 ? 'Recognition' : 'Correct',
          'confidence': .9,
          'skills': {
            'Recognition': i < 4 ? 'failed' : 'passed',
            'Formation': i < 4 ? 'notEvaluated' : 'passed',
            'Stroke order': 'uncertain'
          }
        }),
    ];
Widget dashboard(
        {List<HandwritingAttempt>? rows,
        double scale = 1,
        Brightness brightness = Brightness.light,
        String child = 'one'}) =>
    ProviderScope(
      overrides: [
        activeChildIdProvider.overrideWith((ref) => child),
        handwritingAttemptsProvider(child)
            .overrideWith((ref) => Stream.value(rows ?? samples()))
      ],
      child: MaterialApp(
          theme: brightness == Brightness.light
              ? AppTheme.light
              : ThemeData.dark(),
          builder: (context, widget) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: widget!),
          home: Scaffold(body: HandwritingParentSection(childId: child))),
    );
void main() {
  for (final width in [320.0, 360.0, 393.0, 412.0, 480.0, 800.0]) {
    testWidgets('dashboard renders and scrolls all sections at $width dp',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(dashboard());
      await tester.pumpAndSettle();
      expect(find.text('Writing Progress'), findsOneWidget);
      expect(find.text('/ 88 letters completed'), findsOneWidget);
      expect(find.text('a–z'), findsOneWidget);
      // Everything lives in the existing scroll view; expanding each section
      // exercises the Sinhala grid, long research labels and recent history.
      for (final title in [
        'Letter-by-Letter Progress',
        'Common Letter Confusions',
        'Common Handwriting Difficulties',
        'Recent Practice',
        'Technical Details'
      ]) {
        await tester.ensureVisible(find.text(title));
        await tester.pumpAndSettle();
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: title);
      }
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('large accessible text and dark mode preserve content',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(dashboard(scale: 2, brightness: Brightness.dark));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Handwriting Skills'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Technical Details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Technical Details'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'filters, date range, calendar details, export and letter details work',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(dashboard());
    await tester.pumpAndSettle();
    await tester.tap(find.text('සිංහල'));
    await tester.pumpAndSettle();
    expect(find.text('/ 36 letters completed'), findsOneWidget);
    await tester.tap(find.text('A–Z'));
    await tester.pumpAndSettle();
    expect(find.text('/ 26 letters completed'), findsOneWidget);
    await tester.tap(find.byTooltip('Select date range'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days'));
    await tester.pumpAndSettle();
    expect(find.text('Last 7 days · selected category'), findsOneWidget);
    await tester.tap(find.byTooltip('Export report'));
    await tester.pumpAndSettle();
    expect(find.text('Share filtered report'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(PracticeActivityCalendar));
    await tester.pumpAndSettle();
    final calendar = find.byType(PracticeActivityCalendar);
    final taps = find.descendant(of: calendar, matching: find.byType(InkWell));
    expect(taps, findsNWidgets(14));
    await tester.tap(taps.first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Success rate:'), findsOneWidget);
    await tester.ensureVisible(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Letter-by-Letter Progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Letter-by-Letter Progress'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('A, Completed'), findsOneWidget);
    await tester.ensureVisible(find.bySemanticsLabel('A, Completed'));
    await tester.tap(find.bySemanticsLabel('A, Completed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('4 attempts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('loading and error provide accessible honest states',
      (tester) async {
    final stream = StreamController<List<HandwritingAttempt>>();
    addTearDown(stream.close);
    await tester.pumpWidget(ProviderScope(
        overrides: [
          handwritingAttemptsProvider('one')
              .overrideWith((ref) => stream.stream)
        ],
        child: const MaterialApp(
            home: Scaffold(body: HandwritingParentSection(childId: 'one')))));
    await tester.pump();
    expect(find.bySemanticsLabel('Loading writing progress'), findsOneWidget);
    stream.addError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'switching learners replaces metrics and missing evaluations stay unavailable',
      (tester) async {
    final container = ProviderContainer(overrides: [
      activeChildIdProvider.overrideWith((ref) => 'one'),
      handwritingAttemptsProvider('one')
          .overrideWith((ref) => Stream.value(samples())),
      handwritingAttemptsProvider('two')
          .overrideWith((ref) => Stream.value([])),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            home: Scaffold(
                body: Consumer(
                    builder: (context, ref, _) => HandwritingParentSection(
                        childId: ref.watch(activeChildIdProvider)!))))));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<LearningJourneyCard>(find.byType(LearningJourneyCard))
            .completed,
        2);
    final order = tester
        .widgetList<SkillProgressRow>(find.byType(SkillProgressRow))
        .singleWhere((row) => row.skill == 'Stroke order');
    expect(order.rate, isNull);
    expect(order.evaluated, 0);
    container.read(activeChildIdProvider.notifier).state = 'two';
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<LearningJourneyCard>(find.byType(LearningJourneyCard))
            .completed,
        0);
    expect(find.text('Every journey starts with a letter.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('chart selects real observations without filling missing results',
      (tester) async {
    var opened = -1;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HandwritingProgressChart(dates: [
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 4),
      DateTime(2026, 12, 8)
    ], values: const [
      .5,
      null,
      1
    ], onDetails: (i) => opened = i))));
    await tester.tap(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('View details'), findsOneWidget);
    await tester.tap(find.textContaining('View details'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(find.textContaining('Not enough data yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
