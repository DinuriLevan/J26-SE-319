import 'package:akurin/features/handwriting/models/character_stroke_definition.dart';
import 'package:akurin/features/handwriting/services/handwriting_feedback.dart';
import 'package:akurin/features/handwriting/services/handwriting_feedback_speech_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:async';

class _RecordingPlayer implements AudioPlayer {
  String? asset;
  var plays = 0;
  var stops = 0;

  @override
  Future<Duration?> setAsset(String path,
      {String? package,
      bool preload = true,
      Duration? initialPosition,
      dynamic tag}) async {
    asset = path;
    return null;
  }

  @override
  Future<void> play() async => plays++;

  @override
  Future<void> setVolume(double value) async {}

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTextToSpeechEngine implements HandwritingTextToSpeechEngine {
  String? language;
  double? rate;
  double? volume;
  double? pitch;
  final List<String> spoken = [];
  int stopCalls = 0;
  bool sinhalaAvailable = true;
  final List<String> spokenLocales = [];
  Completer<int>? activeSpeech;
  bool holdSpeech = false;

  @override
  Future<bool> isLanguageAvailable(String locale) async =>
      locale != 'si-LK' || sinhalaAvailable;

  @override
  Future<void> setLanguage(String value) async => language = value;

  @override
  Future<void> setSpeechRate(double value) async => rate = value;

  @override
  Future<void> setVolume(double value) async => volume = value;

  @override
  Future<void> setPitch(double value) async => pitch = value;

  @override
  Future<int> speak(String text) async {
    spoken.add(text);
    spokenLocales.add(language!);
    if (!holdSpeech) return 1;
    activeSpeech = Completer<int>();
    return activeSpeech!.future;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    final speech = activeSpeech;
    if (speech != null && !speech.isCompleted) speech.complete(0);
  }
}

void main() {
  test(
      'recordings take priority over a silent successful TTS engine in both languages',
      () async {
    final engine = _FakeTextToSpeechEngine();
    final player = _RecordingPlayer();
    final service = HandwritingFeedbackSpeechService(
        engine: engine,
        hasRecording: (_) async => true,
        createPlayer: () => player);
    for (final language in HandwritingLanguage.values) {
      await service.speak(HandwritingFeedback.retry, language);
      expect(player.asset, HandwritingFeedback.retry.audioAsset(language));
    }
    expect(player.plays, 2);
    expect(engine.spoken, isEmpty);
  });
  test('a new submission stops an in-progress utterance', () async {
    final engine = _FakeTextToSpeechEngine()..holdSpeech = true;
    final service = HandwritingFeedbackSpeechService(
        engine: engine, hasRecording: (_) async => false);
    final first =
        service.speak(HandwritingFeedback.retry, HandwritingLanguage.english);
    await Future<void>.delayed(Duration.zero);
    expect(engine.activeSpeech!.isCompleted, isFalse);
    engine.holdSpeech = false;
    await service.speak(
        HandwritingFeedback.success, HandwritingLanguage.sinhala);
    await first;
    expect(engine.activeSpeech!.isCompleted, isTrue);
    expect(engine.spokenLocales, ['en-US', 'si-LK']);
  });
  test('selects the requested voice on every language switch', () async {
    final engine = _FakeTextToSpeechEngine();
    final service = HandwritingFeedbackSpeechService(
        engine: engine, hasRecording: (_) async => false);
    for (final language in [
      HandwritingLanguage.english,
      HandwritingLanguage.sinhala,
      HandwritingLanguage.english,
      HandwritingLanguage.sinhala,
    ]) {
      await service.speak(HandwritingFeedback.bigger, language);
    }
    expect(engine.spokenLocales, ['en-US', 'si-LK', 'en-US', 'si-LK']);
    expect(engine.spoken, [
      'Write a little bigger.',
      'අකුර ටිකක් ලොකුවට ලියමු.',
      'Write a little bigger.',
      'අකුර ටිකක් ලොකුවට ලියමු.',
    ]);
  });

  test('uses a matching recording when Sinhala voice is unavailable', () async {
    final engine = _FakeTextToSpeechEngine()..sinhalaAvailable = false;
    final player = _RecordingPlayer();
    final service = HandwritingFeedbackSpeechService(
      engine: engine,
      hasRecording: (asset) async =>
          asset == HandwritingFeedback.bigger.sinhalaAsset,
      createPlayer: () => player,
    );
    await service.speak(HandwritingFeedback.retry, HandwritingLanguage.sinhala);
    expect(player.plays, 0);
    await service.speak(
        HandwritingFeedback.bigger, HandwritingLanguage.sinhala);
    expect(engine.spoken, isEmpty);
    expect(player.asset, HandwritingFeedback.bigger.sinhalaAsset);
    expect(player.plays, 1);
    await service.stop();
    expect(player.stops, 1);
  });
  test('configures local English feedback and speaks exact messages', () async {
    final engine = _FakeTextToSpeechEngine();
    final service = HandwritingFeedbackSpeechService(
        engine: engine, hasRecording: (_) async => false);

    await service.speak(
        HandwritingFeedback.success, HandwritingLanguage.english);
    await service.speak(HandwritingFeedback.retry, HandwritingLanguage.english);

    expect(engine.language, 'en-US');
    expect(engine.rate, 0.45);
    expect(engine.volume, 0.8);
    expect(engine.pitch, 1.0);
    expect(engine.spoken, ['Great job!', 'Let’s try again!']);
    expect(engine.stopCalls, greaterThanOrEqualTo(2));
  });

  test('stop and dispose cancel queued/current feedback safely', () async {
    final engine = _FakeTextToSpeechEngine();
    final service = HandwritingFeedbackSpeechService(
        engine: engine, hasRecording: (_) async => false);

    await service.stop();
    await service.dispose();
    await service.dispose();

    expect(engine.stopCalls, 0);
  });
}
