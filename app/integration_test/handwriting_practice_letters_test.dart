import 'package:akurin/features/handwriting/screens/handwriting_practice_screen.dart';
import 'package:akurin/features/handwriting/screens/english_handwriting_result_screen.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/features/handwriting/letter_samples.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('submit normal and malformed letters through practice',
      (tester) async {
    final classifier = HandwritingClassifier();
    addTearDown(classifier.dispose);
    final failures = <String>[];
    for (final entry in samples.entries) {
      final letter = entry.key;
      for (final valid in [true, false]) {
        await tester.pumpWidget(MaterialApp(
            key: UniqueKey(),
            home: HandwritingPracticeScreen(
                character: letter,
                modelType: letter == letter.toUpperCase()
                    ? HandwritingModelType.englishUppercase
                    : HandwritingModelType.englishLowercase,
                classifier: classifier)));
        await tester.pumpAndSettle();
        final canvas = tester
            .getRect(find.byKey(const ValueKey('handwriting-practice-canvas')));
        for (final stroke in valid ? entry.value.$1 : entry.value.$2) {
          Offset position(Offset p) =>
              canvas.center +
              (p - const Offset(150, 190)) * (canvas.shortestSide / 320);
          final finger = await tester.startGesture(position(stroke.first));
          for (final point in stroke.skip(1)) {
            await finger.moveTo(position(point));
          }
          await finger.up();
        }
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
        await tester.pumpAndSettle();
        final result = find.byType(EnglishHandwritingResultScreen);
        for (var i = 0; i < 60 && result.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final accepted =
            tester.widget<EnglishHandwritingResultScreen>(result).isCorrect;
        debugPrint('PRACTICE $letter valid=$valid accepted=$accepted');
        if (accepted != valid) failures.add('$letter valid=$valid');
      }
    }
    expect(failures, isEmpty);
  });
}
