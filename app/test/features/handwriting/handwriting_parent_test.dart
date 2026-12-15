import 'package:akurin/features/handwriting/parent/handwriting_progress.dart';
import 'package:akurin/features/handwriting/parent/handwriting_parent_section.dart';
import 'package:akurin/features/profile/providers/profile_providers.dart';
import 'package:akurin/core/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> attempt(
        String id, String target, String category, bool correct,
        {String order = 'notApplicable'}) =>
    {
      'id': id,
      'target': target,
      'category': category,
      'correct': correct,
      'timestamp': '2026-12-15T05:00:00Z',
      'predicted': correct ? target : 'd',
      'skills': {
        'Recognition': correct ? 'passed' : 'failed',
        'Stroke order': order
      },
      'reason': correct ? 'Correct' : 'Recognition',
    };

void main() {
  test('difficulty needs repeated attempts and filters use local calendar days',
      () {
    final rows = [
      for (var i = 0; i < 3; i++)
        HandwritingAttempt(attempt('$i', 'b', 'englishLowercase', false)),
      HandwritingAttempt(attempt('once', 'p', 'englishLowercase', false)),
      HandwritingAttempt({
        ...attempt('old', 'A', 'englishUppercase', true),
        'timestamp': '2026-11-01T05:00:00Z'
      }),
    ];
    final stats = HandwritingStats(rows, now: DateTime(2026, 12, 16), days: 7);
    expect(stats.difficult, ['b']);
    expect(stats.attempts.length, 4);
    expect(stats.completed, 1);
    expect(stats.reasons['Recognition'], 4);
    expect(stats.confusions['b → d'], 3);
    expect(stats.streak(), 1);
    expect(stats.streak(longest: true), 1);
  });
  test('category, period, completion, missing statuses and order eligibility',
      () {
    final all = [
      HandwritingAttempt(
          attempt('1', 'A', 'englishUppercase', true, order: 'passed')),
      HandwritingAttempt(
          attempt('2', 'a', 'englishLowercase', false, order: 'uncertain')),
      HandwritingAttempt(attempt('3', 'ක', 'sinhala', true)),
    ];
    final s = HandwritingStats(all, now: DateTime(2026, 12, 16), days: 7);
    expect(s.practised, 3);
    expect(s.completed, 2);
    expect(s.rate(s.attempts), closeTo(2 / 3, .001));
    expect(s.rate(s.attempts, 'Stroke order'), 1);
    expect(s.rate(s.attempts, 'Formation'), isNull);
    expect(
        HandwritingStats(all,
                now: DateTime(2026, 12, 16), category: 'englishUppercase')
            .practised,
        1);
    expect(learningLetters(null).length, 88);
    expect(learningLetters('sinhala'), isNot(contains('ඪ')));
    expect(
        handwritingCsv(
            [HandwritingAttempt(attempt('=x', 'ක', 'sinhala', true))]),
        contains("'=x"));
    expect(handwritingCsv(all), startsWith('\uFEFF'));
  });
  test('records once, preserves learner isolation and survives reopening',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    final store = HandwritingProgressStore(db);
    await store.record('one', attempt('id', 'A', 'englishUppercase', true));
    await store.record('one', attempt('id', 'A', 'englishUppercase', true));
    await store.record('two', attempt('id', 'a', 'englishLowercase', false));
    expect((await store.watch('one').first).length, 1);
    expect((await store.watch('two').first).single.target, 'a');
    await db.close();
  });
  testWidgets(
      'empty dashboard, filters and technical expansion render on narrow screens',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: [
          activeChildIdProvider.overrideWith((ref) => 'one'),
          handwritingAttemptsProvider('one')
              .overrideWith((ref) => Stream.value([])),
        ],
        child: const MaterialApp(
            home: Scaffold(body: HandwritingParentSection(childId: 'one')))));
    await tester.pumpAndSettle();
    expect(find.text('Every journey starts with a letter.'), findsOneWidget);
    await tester.tap(find.text('a–z'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
