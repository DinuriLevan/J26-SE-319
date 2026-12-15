import 'dart:io';
import 'dart:ui' as ui;
import 'package:akurin/core/db/app_database.dart';
import 'package:akurin/core/theme/app_theme.dart';
import 'package:akurin/features/handwriting/parent/handwriting_parent_section.dart';
import 'package:akurin/features/handwriting/parent/handwriting_dashboard_widgets.dart';
import 'package:akurin/features/handwriting/parent/handwriting_progress.dart';
import 'package:akurin/features/profile/providers/profile_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
      'dashboard renders persisted attempts, filters and detail sections on Android',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final store = HandwritingProgressStore(db);
    final boundary = GlobalKey();
    Future<void> capture(String name) async {
      if (!const bool.fromEnvironment('DASHBOARD_CAPTURE')) return;
      await tester.pumpAndSettle();
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = await getApplicationDocumentsDirectory();
      await File('${directory.path}/dashboard-$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    }

    await tester.pumpWidget(ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          activeChildIdProvider.overrideWith((ref) => 'test-learner')
        ],
        child: MaterialApp(
            theme: AppTheme.light,
            home: RepaintBoundary(
                key: boundary,
                child: Scaffold(
                    appBar:
                        AppBar(title: const Text('Parent dashboard · Learner')),
                    body: const HandwritingParentSection(
                        childId: 'test-learner'))))));
    await tester.pumpAndSettle();
    expect(find.text('Every journey starts with a letter.'), findsOneWidget);
    await capture('empty');
    await store.record('test-learner', {
      'id': 'first',
      'timestamp': DateTime.now()
          .subtract(const Duration(minutes: 1))
          .toUtc()
          .toIso8601String(),
      'target': 'A',
      'category': 'englishUppercase',
      'correct': true,
      'reason': 'Correct',
      'skills': {'Recognition': 'passed'}
    });
    await tester.pumpAndSettle();
    await capture('one-attempt');
    for (var i = 0; i < 18; i++) {
      final category = i < 6
          ? 'englishUppercase'
          : i < 12
              ? 'englishLowercase'
              : 'sinhala';
      final letter = i < 6
          ? 'A'
          : i < 12
              ? 'b'
              : 'ක';
      final correct = i < 6 || i >= 12;
      await store.record('test-learner', {
        'id': '$i',
        'timestamp': DateTime.now()
            .subtract(Duration(days: i % 14, minutes: 2))
            .toUtc()
            .toIso8601String(),
        'target': letter,
        'category': category,
        'correct': correct,
        'predicted': correct ? letter : 'd',
        'reason': correct ? 'Correct' : 'Recognition',
        'confidence': .91,
        'skills': {
          for (final skill in skills)
            skill: correct
                ? 'passed'
                : skill == 'Recognition'
                    ? 'failed'
                    : 'notEvaluated'
        }
      });
    }
    await tester.pumpAndSettle();
    expect(find.text('/ 88 letters completed'), findsOneWidget);
    await capture('overview');
    await tester.tap(find.text('a–z'));
    await tester.pumpAndSettle();
    expect(find.text('/ 26 letters completed'), findsOneWidget);
    await capture('lowercase');
    await tester.tap(find.text('සිංහල'));
    await tester.pumpAndSettle();
    expect(find.text('/ 36 letters completed'), findsOneWidget);
    await capture('sinhala');
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    for (final (title, name) in [
      ('Practice Activity', 'activity'),
      ('Handwriting Skills', 'skills'),
      ("Let's Practise Together", 'practice'),
      ('Progress Over Time', 'chart'),
      ('Technical Details', 'technical')
    ]) {
      await tester.ensureVisible(find.text(title));
      await tester.pumpAndSettle();
      if (name == 'technical') {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }
      await capture(name);
      expect(tester.takeException(), isNull);
    }
    await tester.ensureVisible(find.text('Letter-by-Letter Progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Letter-by-Letter Progress'));
    await tester.pumpAndSettle();
    await capture('letters');
    expect(find.byType(PracticeActivityCalendar), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (const bool.fromEnvironment('DASHBOARD_CAPTURE')) {
      debugPrint('DASHBOARD_SCREENSHOTS_READY');
      await tester
          .runAsync(() => Future<void>.delayed(const Duration(seconds: 25)));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await db.close();
  });
}
