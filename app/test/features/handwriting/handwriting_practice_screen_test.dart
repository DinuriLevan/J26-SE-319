import 'package:akurin/features/handwriting/services/handwriting_feedback.dart';
import 'package:akurin/core/theme/app_theme.dart';
import 'package:akurin/features/handwriting/data/sinhala_strokes.dart';
import 'package:akurin/features/handwriting/models/character_stroke_definition.dart';
import 'package:akurin/features/handwriting/models/handwriting_prediction.dart';
import 'package:akurin/features/handwriting/screens/handwriting_practice_screen.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/services/handwriting_feedback_speech_service.dart';
import 'package:akurin/features/handwriting/services/handwriting_formation_validator.dart';
import 'package:akurin/features/handwriting/services/handwriting_image_preprocessor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeClassifier implements HandwritingClassifierClient {
  _FakeClassifier(this.prediction);

  final HandwritingPrediction prediction;
  HandwritingModelType? receivedModelType;
  String? receivedExpectedCharacter;
  PreprocessedHandwriting? receivedHandwriting;

  @override
  Future<HandwritingPrediction> predict({
    required HandwritingModelType modelType,
    required PreprocessedHandwriting handwriting,
    required String expectedCharacter,
  }) async {
    receivedModelType = modelType;
    receivedExpectedCharacter = expectedCharacter;
    receivedHandwriting = handwriting;
    expect(handwriting.width, 224);
    expect(handwriting.height, 224);
    return prediction;
  }

  @override
  void dispose() {}
}

class _FakeFormationValidator implements HandwritingFormationValidatorClient {
  const _FakeFormationValidator(this.result);

  final FormationValidationResult result;

  @override
  FormationValidationResult validate({
    required String target,
    required HandwritingLanguage language,
    required List<List<Offset>> strokes,
    required Size sourceSize,
  }) =>
      result;
}

class _FakeFeedbackSpeechService implements HandwritingFeedbackSpeechClient {
  _FakeFeedbackSpeechService({this.failWhenSpeaking = false});

  final bool failWhenSpeaking;
  int successCalls = 0;
  int retryCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;

  final utterances = <(HandwritingFeedback, HandwritingLanguage)>[];

  @override
  Future<void> speak(
      HandwritingFeedback feedback, HandwritingLanguage language) async {
    utterances.add((feedback, language));
    if (feedback == HandwritingFeedback.success) {
      successCalls++;
    } else if (feedback != HandwritingFeedback.blank) {
      retryCalls++;
    }
    if (failWhenSpeaking) throw StateError('TTS unavailable');
  }

  @override
  Future<void> stop() async => stopCalls++;

  @override
  Future<void> dispose() async => disposeCalls++;
}

void main() {
  testWidgets('a cancelled stroke and a second pointer leave no ink',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: HandwritingPracticeScreen(
      character: 'i',
      modelType: HandwritingModelType.englishLowercase,
    )));
    final pad = find.byKey(const ValueKey('handwriting-practice-canvas'));
    final center = tester.getCenter(pad);
    final primary = await tester.startGesture(center);
    await primary.moveBy(const Offset(0, 30));
    final secondary = await tester.startGesture(center + const Offset(30, 0));
    await secondary.moveBy(const Offset(0, 30));
    await primary.cancel();
    await secondary.up();
    await tester.pump();
    final clear = find.widgetWithText(OutlinedButton, 'Clear and Try Again');
    expect(tester.widget<OutlinedButton>(clear).onPressed, isNull);
    await tester.tapAt(center);
    await tester.pump();
    expect(tester.widget<OutlinedButton>(clear).onPressed, isNotNull);
    await tester.tap(clear);
    await tester.pump();
    expect(tester.widget<OutlinedButton>(clear).onPressed, isNull);
  });
  for (final (target, type, language) in [
    ('a', HandwritingModelType.englishLowercase, HandwritingLanguage.english),
    ('ක', HandwritingModelType.sinhala, HandwritingLanguage.sinhala),
  ]) {
    testWidgets(
        '$target submits success, placement correction and wrong letter',
        (tester) async {
      for (final (predicted, top, bottom, expected) in [
        (
          target,
          type == HandwritingModelType.sinhala ? .35 : .40,
          type == HandwritingModelType.sinhala ? .65 : .60,
          HandwritingFeedback.success
        ),
        (target, .22, .43, HandwritingFeedback.lower),
        ('?', .4, .6, HandwritingFeedback.retry),
      ]) {
        final speech = _FakeFeedbackSpeechService();
        final classifier = _FakeClassifier(HandwritingPrediction(
          character: predicted,
          confidence: .96,
          predictedIndex: 0,
          rawScores: const [.96],
        ));
        await tester.pumpWidget(MaterialApp(
            key: UniqueKey(),
            home: HandwritingPracticeScreen(
              character: target,
              modelType: type,
              classifier: classifier,
              feedbackSpeechService: speech,
              formationValidator:
                  const _FakeFormationValidator(FormationValidationResult(
                orientationEvaluated: true,
                orientationCorrect: true,
                strokeCountCorrect: null,
                strokeOrderCorrect: null,
                similarityScore: 1,
                feedback: null,
                actualStrokeCount: 1,
                expectedStrokeCount: 1,
                normalizedBounds: Rect.fromLTWH(0, 0, 1, 1),
              )),
            )));
        final rect = tester
            .getRect(find.byKey(const ValueKey('handwriting-practice-canvas')));
        final start = rect.topLeft + Offset(rect.width * .4, rect.height * top);
        final end =
            rect.topLeft + Offset(rect.width * .6, rect.height * bottom);
        final pen = await tester.startGesture(start);
        for (var i = 1; i <= 60; i++) {
          await pen.moveTo(Offset.lerp(start, end, i / 60)!);
        }
        await pen.up();
        await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
        await tester.runAsync(() async {
          for (var i = 0;
              i < 100 && classifier.receivedModelType == null;
              i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpAndSettle();
        expect(find.text(expected.text(language)), findsOneWidget);
        expect(speech.utterances, [(expected, language)]);
      }
    });
  }

  testWidgets('empty canvas asks the child to write first', (tester) async {
    final speech = _FakeFeedbackSpeechService();
    final classifier = _FakeClassifier(
      const HandwritingPrediction(
        character: 'A',
        confidence: 0.96,
        predictedIndex: 0,
        rawScores: [0.96],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HandwritingPracticeScreen(
          character: 'A',
          modelType: HandwritingModelType.englishUppercase,
          classifier: classifier,
          feedbackSpeechService: speech,
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
    await tester.pump();

    expect(find.text('Let’s write the letter first.'), findsWidgets);
    expect(classifier.receivedModelType, isNull);
    expect(speech.successCalls, 0);
    expect(speech.retryCalls, 0);
  });

  testWidgets('English Submit opens a technical-data-free success page', (
    tester,
  ) async {
    final speech = _FakeFeedbackSpeechService();
    final classifier = _FakeClassifier(
      const HandwritingPrediction(
        character: 'A',
        confidence: 0.96,
        predictedIndex: 0,
        rawScores: [0.96],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HandwritingPracticeScreen(
          character: 'A',
          modelType: HandwritingModelType.englishUppercase,
          classifier: classifier,
          feedbackSpeechService: speech,
        ),
      ),
    );

    await _writeAlignedA(tester, verticalShift: -.21);
    await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
    await tester.runAsync(() async {
      for (var attempt = 0;
          attempt < 100 && classifier.receivedModelType == null;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Write a little lower.'), findsOneWidget);
    expect(speech.utterances.last,
        (HandwritingFeedback.lower, HandwritingLanguage.english));
    expect(speech.retryCalls, 1);
    await tester.tap(find.byKey(const ValueKey('try-again')));
    await tester.pumpAndSettle();
    classifier.receivedModelType = null;
    speech.retryCalls = 0;
    await _writeAlignedA(tester, crossbarFirst: true);
    await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
    await tester.runAsync(() async {
      for (var attempt = 0;
          attempt < 100 && classifier.receivedModelType == null;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    expect(speech.utterances.last,
        (HandwritingFeedback.strokeOrder, HandwritingLanguage.english));
    await tester.tap(find.byKey(const ValueKey('try-again')));
    await tester.pumpAndSettle();
    classifier.receivedModelType = null;
    speech.retryCalls = 0;
    await _writeAlignedA(tester);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
    await tester.pump();
    await tester.runAsync(() async {
      for (var attempt = 0;
          attempt < 100 && classifier.receivedModelType == null;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pump();
    await tester.pumpAndSettle();

    expect(classifier.receivedModelType, HandwritingModelType.englishUppercase);
    expect(classifier.receivedExpectedCharacter, 'A');
    final modelInput = classifier.receivedHandwriting!;
    expect(modelInput.rgbBytes.take(3), everyElement(255));
    expect(
      modelInput.rgbBytes.any((channel) => channel < 10),
      isTrue,
      reason: 'The hidden model canvas should contain black stroke pixels.',
    );
    expect(find.textContaining('Target:'), findsNothing);
    expect(find.textContaining('Prediction:'), findsNothing);
    expect(find.textContaining('Confidence:'), findsNothing);
    expect(find.text('Great job!'), findsOneWidget);
    expect(find.byKey(const ValueKey('success-animation')), findsOneWidget);
    expect(speech.successCalls, 1);
    expect(speech.retryCalls, 0);

    await tester.pump(const Duration(seconds: 1));
    expect(speech.successCalls, 1, reason: 'Rebuilds must not repeat speech.');

    expect(find.text('Next Letter'), findsOneWidget);
    expect(find.text('Back to Letters'), findsOneWidget);
  });

  testWidgets(
    'high-confidence target prediction is rejected when formation is mirrored',
    (tester) async {
      final speech = _FakeFeedbackSpeechService();
      final classifier = _FakeClassifier(
        const HandwritingPrediction(
          character: 'B',
          confidence: 1,
          predictedIndex: 1,
          rawScores: [0, 1],
        ),
      );
      const mirroredFormation = FormationValidationResult(
        orientationEvaluated: true,
        orientationCorrect: false,
        strokeCountCorrect: null,
        strokeOrderCorrect: null,
        similarityScore: 0.3,
        feedback: 'Good try! Check the direction of the letter.',
        actualStrokeCount: 1,
        expectedStrokeCount: 3,
        normalizedBounds: Rect.fromLTWH(0, 0, 1, 1),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: HandwritingPracticeScreen(
            character: 'B',
            modelType: HandwritingModelType.englishUppercase,
            classifier: classifier,
            formationValidator:
                const _FakeFormationValidator(mirroredFormation),
            feedbackSpeechService: speech,
          ),
        ),
      );

      await tester.drag(
        find.byKey(const ValueKey('handwriting-practice-canvas')),
        const Offset(80, 120),
      );
      await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
      await tester.runAsync(() async {
        for (var attempt = 0;
            attempt < 100 && classifier.receivedModelType == null;
            attempt++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();

      expect(find.textContaining('Target:'), findsNothing);
      expect(find.textContaining('Prediction:'), findsNothing);
      expect(find.textContaining('Confidence:'), findsNothing);
      expect(find.text('Great job!'), findsNothing);
      expect(find.text('Let’s try again!'), findsOneWidget);
      expect(find.byKey(const ValueKey('retry-animation')), findsOneWidget);
      expect(speech.successCalls, 0);
      expect(speech.retryCalls, 1);

      final stopsBeforeRetry = speech.stopCalls;
      await tester.tap(find.byKey(const ValueKey('try-again')));
      await tester.pumpAndSettle();

      expect(speech.stopCalls, greaterThan(stopsBeforeRetry));
      expect(find.text('Write B'), findsOneWidget);
      expect(find.text('Let’s try again!'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
      await tester.pump();
      expect(find.text('Let’s write the letter first.'), findsWidgets);
    },
  );

  testWidgets('English result remains visible when speech fails', (
    tester,
  ) async {
    final speech = _FakeFeedbackSpeechService(failWhenSpeaking: true);
    final classifier = _FakeClassifier(
      const HandwritingPrediction(
        character: 'A',
        confidence: 0.96,
        predictedIndex: 0,
        rawScores: [0.96],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HandwritingPracticeScreen(
          character: 'A',
          modelType: HandwritingModelType.englishUppercase,
          classifier: classifier,
          feedbackSpeechService: speech,
        ),
      ),
    );

    await _writeAlignedA(tester);
    await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
    await tester.runAsync(() async {
      for (var attempt = 0;
          attempt < 100 && classifier.receivedModelType == null;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();

    expect(find.text('Great job!'), findsOneWidget);
    expect(speech.successCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Sinhala success uses the shared result page and Sinhala voice request', (
    tester,
  ) async {
    final speech = _FakeFeedbackSpeechService();
    final classifier = _FakeClassifier(
      const HandwritingPrediction(
        character: 'අ',
        confidence: 0.96,
        predictedIndex: 0,
        rawScores: [0.96],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HandwritingPracticeScreen(
          character: 'අ',
          modelType: HandwritingModelType.sinhala,
          classifier: classifier,
          feedbackSpeechService: speech,
        ),
      ),
    );

    final canvas = tester
        .getRect(find.byKey(const ValueKey('handwriting-practice-canvas')));
    final path = sinhalaStrokes['අ']!.strokes.single.buildPath(canvas.size);
    final metric = path.computeMetrics().single;
    final bounds = path.getBounds();
    final scale = canvas.height * .465 / bounds.height;
    Offset at(double t) {
      final point = metric.getTangentForOffset(metric.length * t)!.position;
      return Offset(canvas.center.dx + (point.dx - bounds.center.dx) * scale,
          canvas.top + canvas.height * .35 + (point.dy - bounds.top) * scale);
    }

    final pen = await tester.startGesture(at(0));
    for (var i = 1; i <= 120; i++) {
      await pen.moveTo(at(i / 120));
    }
    await pen.up();
    await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
    await tester.runAsync(() async {
      for (var attempt = 0;
          attempt < 100 && classifier.receivedModelType == null;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();

    expect(find.text('හරිම හොඳයි!'), findsOneWidget);
    expect(classifier.receivedModelType, HandwritingModelType.sinhala);
    expect(find.textContaining('Prediction:'), findsNothing);
    expect(find.textContaining('Confidence:'), findsNothing);
    expect(find.text('Great job!'), findsNothing);
    expect(speech.utterances,
        [(HandwritingFeedback.success, HandwritingLanguage.sinhala)]);
    expect(speech.retryCalls, 0);
  });
}

Future<void> _writeAlignedA(WidgetTester tester,
    {double verticalShift = 0, bool crossbarFirst = false}) async {
  final canvas =
      tester.getRect(find.byKey(const ValueKey('handwriting-practice-canvas')));
  Offset at(double x, double y) =>
      canvas.topLeft +
      Offset(canvas.width * x, canvas.height * (y + verticalShift));
  final strokes = [
    [at(.35, .75), at(.5, .25), at(.65, .75)],
    [at(.43, .52), at(.57, .52)],
  ];
  for (final points in crossbarFirst ? strokes.reversed : strokes) {
    final pen = await tester.startGesture(points.first);
    for (var i = 1; i < points.length; i++) {
      for (var step = 1; step <= 12; step++) {
        await pen.moveTo(Offset.lerp(points[i - 1], points[i], step / 12)!);
      }
    }
    await pen.up();
  }
}
