// Test-only loopback server via adb reverse. No candidate in the asset bundle.
import 'dart:io';
import 'dart:math' as math;

import 'package:akurin/features/handwriting/screens/handwriting_practice_screen.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/services/handwriting_formation_validator.dart';
import 'package:akurin/features/handwriting/services/handwriting_image_preprocessor.dart';
import 'package:akurin/features/handwriting/services/sinhala_recognition.dart';
import 'package:akurin/features/handwriting/models/character_stroke_definition.dart';
import 'package:flutter/foundation.dart' show consolidateHttpClientResponseBytes;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/features/handwriting/sinhala_attempts.dart';
import '../test/features/handwriting/sinhala_followup_attempts.dart';
import '../test/features/handwriting/sinhala_evening_attempts.dart';
import 'handwriting_real_inference_test.dart' as fixtures;

class _Candidate extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == HandwritingModelType.sinhala.modelAsset) {
      final client = HttpClient();
      try {
        final request = await client.getUrl(
            Uri.parse('http://127.0.0.1:8765/sinhala_candidate_model.tflite'));
        final response = await request.close();
        expect(response.statusCode, 200);
        return ByteData.sublistView(
            await consolidateHttpClientResponseBytes(response));
      } finally {
        client.close();
      }
    }
    return rootBundle.load(key);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('compare Sinhala candidate with production', (tester) async {
    const type = HandwritingModelType.sinhala;
    const size = Size(300, 400);
    final demos = fixtures.sinhalaDemoPaths();
    for (final name in ['installed', 'candidate']) {
      final classifier = HandwritingClassifier(
          assetBundle: name == 'candidate' ? _Candidate() : rootBundle);
      addTearDown(classifier.dispose);
      for (final entry in eveningAttempts.entries) {
        final points = entry.value.expand((s) => s);
        final bounds = points
            .map((p) => Rect.fromPoints(p, p))
            .reduce((a, b) => a.expandToInclude(b));
        for (final scale in [.4, .8]) {
          await tester.pumpWidget(MaterialApp(
              key: UniqueKey(),
              home: HandwritingPracticeScreen(
                  character: entry.key,
                  modelType: type,
                  classifier: classifier)));
          await tester.pumpAndSettle();
          final canvas = tester.getRect(
              find.byKey(const ValueKey('handwriting-practice-canvas')));
          Offset position(Offset p) =>
              canvas.center +
              (p - bounds.center) *
                  (scale * canvas.shortestSide / bounds.longestSide);
          for (final path in entry.value) {
            final finger = await tester.startGesture(position(path.first));
            for (final p in path.skip(1)) {
              await finger.moveTo(position(p));
            }
            await finger.up();
          }
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
          final success = find.text('✓ Correct!');
          final retry = find.text('Needs Practice — Try Again');
          for (int i = 0;
              i < 100 && success.evaluate().isEmpty && retry.evaluate().isEmpty;
              i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(success.evaluate().length + retry.evaluate().length, 1);
          debugPrint(
              'CANVAS,$name,$scale,${entry.key},${success.evaluate().isNotEmpty}');
        }
      }
      final random = math.Random(42);
      for (final (source, group) in [
        (
          'partial',
          {
            for (final e in demos.entries)
              e.key: [
                e.value
                    .reduce((a, b) => a.length > b.length ? a : b)
                    .take((e.value.map((s) => s.length).reduce(math.max) * .5)
                        .ceil())
                    .toList()
              ]
          }
        ),
        (
          'random',
          {
            for (final l in demos.keys)
              l: [
                [
                  for (int i = 0; i < 18; i++)
                    Offset(random.nextDouble() * 245, random.nextDouble() * 300)
                ]
              ]
          }
        ),
        ('thin', demos),
        ('thick', demos),
        ('evening', eveningAttempts),
        ('demo', demos),
        (
          'mirrored',
          {
            for (final e in demos.entries)
              e.key: [
                for (final path in e.value)
                  [
                    for (final point in path)
                      Offset(size.width - point.dx, point.dy)
                  ]
              ]
          }
        ),
        (
          'scribble',
          {
            for (final letter in demos.keys)
              letter: [
                [
                  for (int i = 0; i < 30; i++)
                    Offset(i * 9, i.isEven ? 20 : 300)
                ]
              ]
          }
        ),
        ('first', sinhalaAttempts),
        ('follow', followupAttempts)
      ]) {
        for (final entry in group.entries) {
          final paths = entry.value;
          final letter = entry.key;
          final image =
              await const HandwritingImagePreprocessor().preprocessStrokes(
                  strokes: paths,
                  sourceSize: size,
                  outputStrokeWidth: source == 'thin'
                      ? 6
                      : source == 'thick'
                          ? 12
                          : type.modelInputStrokeWidth);
          final formation = const HandwritingFormationValidator().validate(
              target: letter,
              language: HandwritingLanguage.sinhala,
              strokes: paths,
              sourceSize: size);
          final watch = Stopwatch()..start();
          final first = await classifier.predict(
              modelType: type, handwriting: image, expectedCharacter: letter);
          watch.stop();
          final retry = formation.formationCorrect &&
                  source != 'thin' &&
                  source != 'thick'
              ? await retrySinhalaRead(
                  first: first,
                  strokes: paths,
                  size: size,
                  classifier: classifier,
                  expectedCharacter: letter)
              : null;
          final result = retry?.prediction ?? first;
          final pass = formation.finalCorrect(
              recognitionCorrect: result.character == letter &&
                  result.confidence >=
                      HandwritingClassifier.confidenceThreshold);
          expect(result.rawScores, hasLength(36));
          if (source == 'demo' &&
              result.character != letter &&
              result.confidence >= HandwritingClassifier.confidenceThreshold) {
            final wrong = const HandwritingFormationValidator().validate(
                target: result.character,
                language: HandwritingLanguage.sinhala,
                strokes: paths,
                sourceSize: size);
            debugPrint(
                'WRONG,$name,$letter,${result.character},${wrong.formationCorrect}');
          }
          if (source == 'scribble' ||
              formation.orientationState == 'MIRRORED') {
            expect(pass, isFalse);
          }
          debugPrint(
              'COMPARE,$name,$source,$letter,${result.character},${result.confidence},$pass,${watch.elapsedMicroseconds}');
        }
      }
    }
  }, skip: !const bool.fromEnvironment('COMPARE_SINHALA'));
}
