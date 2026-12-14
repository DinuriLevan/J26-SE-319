import 'package:akurin/features/handwriting/screens/handwriting_practice_screen.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/widgets/handwriting_guideline_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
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
