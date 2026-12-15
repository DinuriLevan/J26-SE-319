import 'package:akurin/features/handwriting/screens/handwriting_practice_screen.dart';
import 'package:akurin/features/handwriting/models/handwriting_prediction.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/models/character_stroke_definition.dart';
import 'package:akurin/features/handwriting/services/handwriting_feedback.dart';
import 'package:akurin/features/handwriting/services/handwriting_feedback_speech_service.dart';
import 'package:akurin/features/handwriting/services/handwriting_image_preprocessor.dart';
import 'package:akurin/features/handwriting/widgets/handwriting_guideline_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final language in HandwritingLanguage.values) {
    testWidgets('bundled ${language.name} feedback plays on Android',
        (tester) async {
      final player = AudioPlayer();
      final service = HandwritingFeedbackSpeechService(
        engine: _UnavailableVoice(),
        createPlayer: () => player,
      );
      try {
        for (final message in [
          HandwritingFeedback.success,
          HandwritingFeedback.retry,
          HandwritingFeedback.bigger,
        ]) {
          final completed = player.processingStateStream
              .firstWhere((state) => state == ProcessingState.completed)
              .timeout(const Duration(seconds: 12));
          await service.speak(message, language);
          await completed;
          expect(player.position, greaterThan(Duration.zero));
          await service.stop();
        }
      } finally {
        await service.dispose();
      }
    });
  }
  testWidgets('reports the Android engine and Sinhala voice availability',
      (tester) async {
    final tts = FlutterTts();
    final adapter = FlutterHandwritingTextToSpeechEngine(flutterTts: tts);
    final engines = await tts.getEngines;
    final available = await tts.isLanguageAvailable('si-LK');
    final initialized = await tts.setLanguage('si-LK');
    final voices = await tts.getVoices;
    final sinhalaVoices = (voices as List)
        .whereType<Map>()
        .where((voice) => voice['locale'].toString().startsWith('si'));
    final usable = await adapter.isLanguageAvailable('si-LK');
    debugPrint('HANDWRITING TTS engines=$engines si-LK available=$available '
        'initialized=$initialized voices=${sinhalaVoices.toList()} usable=$usable');
    if (usable) {
      await tts.awaitSpeakCompletion(true);
      final result = await tts.speak('හරිම හොඳයි!');
      debugPrint('HANDWRITING TTS Sinhala completion result=$result');
    }
    await tts.stop();
  });
  testWidgets('Submit distinguishes placement and stroke order for A',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: HandwritingPracticeScreen(
        character: 'A',
        modelType: HandwritingModelType.englishUppercase,
        classifier: _RecognizedA(),
      ),
    ));
    for (final (shift, crossbarFirst) in [
      (-.20, false),
      (0.0, true),
      (0.0, false)
    ]) {
      final rect = tester
          .getRect(find.byKey(const ValueKey('handwriting-practice-canvas')));
      Offset at(double x, double y) =>
          rect.topLeft + Offset(rect.width * x, rect.height * (y + shift));
      final strokes = [
        [at(.34, .75), at(.50, .25), at(.66, .75)],
        [at(.42, .53), at(.58, .53)],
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
      if (shift != 0 || crossbarFirst) {
        expect(
            find.text(crossbarFirst
                ? HandwritingFeedback.strokeOrder.english
                : 'Write a little lower.'),
            findsOneWidget);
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

class _UnavailableVoice implements HandwritingTextToSpeechEngine {
  @override
  Future<bool> isLanguageAvailable(String language) async => false;

  @override
  Future<int> setLanguage(String language) async => 0;

  @override
  Future<void> stop() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
