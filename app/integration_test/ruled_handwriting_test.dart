import 'package:akurin/features/handwriting/screens/handwriting_practice_screen.dart';
import 'package:akurin/features/handwriting/models/handwriting_prediction.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/services/handwriting_image_preprocessor.dart';
import 'package:akurin/features/handwriting/widgets/handwriting_guideline_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Submit distinguishes an aligned A from the same raised A',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: HandwritingPracticeScreen(
        character: 'A',
        modelType: HandwritingModelType.englishUppercase,
        classifier: _RecognizedA(),
      ),
    ));
    for (final shift in [-.20, 0.0]) {
      final rect = tester
          .getRect(find.byKey(const ValueKey('handwriting-practice-canvas')));
      Offset at(double x, double y) =>
          rect.topLeft + Offset(rect.width * x, rect.height * (y + shift));
      for (final points in [
        [at(.34, .75), at(.50, .25), at(.66, .75)],
        [at(.42, .53), at(.58, .53)],
      ]) {
        final pen = await tester.startGesture(points.first);
        for (var i = 1; i < points.length; i++) {
          for (var step = 1; step <= 12; step++) {
            await pen.moveTo(Offset.lerp(points[i - 1], points[i], step / 12)!);
          }
        }
        await pen.up();
      }
      await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
      for (var i = 0;
          i < 60 &&
              find
                  .byKey(const ValueKey('english-result-message'))
                  .evaluate()
                  .isEmpty;
          i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      if (shift != 0) {
        expect(find.text('Try writing a little lower.'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('try-again')));
        await tester.pumpAndSettle();
      } else {
        expect(find.text('Great job!'), findsOneWidget);
      }
    }
  });
  testWidgets('ruled practice pads accept drawing and clear on Android',
      (tester) async {
    for (final (letter, type) in [
      ('A', HandwritingModelType.englishUppercase),
      ('g', HandwritingModelType.englishLowercase),
      ('ක', HandwritingModelType.sinhala)
    ]) {
      await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: HandwritingPracticeScreen(character: letter, modelType: type)));
      await tester.pumpAndSettle();
      expect(find.byType(RuledHandwritingBackground), findsOneWidget);
      final pad = find.byKey(const ValueKey('handwriting-practice-canvas'));
      await tester.drag(pad, const Offset(60, 100));
      await tester.pump();
      await tester.tap(find.text('Clear and Try Again'));
      await tester.pump();
      expect(find.byType(RuledHandwritingBackground), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}

class _RecognizedA implements HandwritingClassifierClient {
  @override
  Future<HandwritingPrediction> predict({
    required HandwritingModelType modelType,
    required PreprocessedHandwriting handwriting,
    required String expectedCharacter,
  }) async =>
      const HandwritingPrediction(
        character: 'A',
        confidence: .96,
        predictedIndex: 0,
        rawScores: [.96],
      );

  @override
  void dispose() {}
}
