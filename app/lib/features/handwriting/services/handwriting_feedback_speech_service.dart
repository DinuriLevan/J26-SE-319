import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'package:just_audio/just_audio.dart';
import '../models/character_stroke_definition.dart';
import 'handwriting_feedback.dart';

abstract interface class HandwritingFeedbackSpeechClient {
  Future<void> speak(
      HandwritingFeedback feedback, HandwritingLanguage language);

  Future<void> stop();

  Future<void> dispose();
}

/// Small adapter that keeps the platform plugin out of the result UI and
/// makes the speech behaviour independently testable.
abstract interface class HandwritingTextToSpeechEngine {
  Future<bool> isLanguageAvailable(String language);

  Future<dynamic> setLanguage(String language);

  Future<dynamic> setSpeechRate(double rate);

  Future<dynamic> setVolume(double volume);

  Future<dynamic> setPitch(double pitch);

  Future<dynamic> speak(String text);

  Future<dynamic> stop();
}

class FlutterHandwritingTextToSpeechEngine
    implements HandwritingTextToSpeechEngine {
  FlutterHandwritingTextToSpeechEngine({FlutterTts? flutterTts})
      : _flutterTts = flutterTts ?? FlutterTts();

  final FlutterTts _flutterTts;

  @override
  Future<bool> isLanguageAvailable(String language) async {
    if (await _flutterTts.isLanguageAvailable(language) != true) return false;
    if (language != 'si-LK') return true;
    final voices = await _flutterTts.getVoices;
    if (voices is! List) return false;
    final matching = voices.whereType<Map>().where((voice) {
      final locale = voice['locale'];
      return locale is String &&
          locale.toLowerCase().replaceAll('_', '-').split('-').first == 'si' &&
          voice['name'] is String &&
          !(voice['features']?.toString().contains('notInstalled') ?? false);
    }).toList()
      ..sort((a, b) => (a['network_required'] == '1' ? 1 : 0)
          .compareTo(b['network_required'] == '1' ? 1 : 0));
    for (final voice in matching) {
      if (await _flutterTts.setVoice({
            'name': voice['name'] as String,
            'locale': voice['locale'] as String,
          }) ==
          1) {
        return true;
      }
    }
    return false;
  }

  @override
  Future<dynamic> setLanguage(String language) async {
    await _flutterTts.awaitSpeakCompletion(true);
    return _flutterTts.setLanguage(language);
  }

  @override
  Future<dynamic> setSpeechRate(double rate) => _flutterTts.setSpeechRate(rate);

  @override
  Future<dynamic> setVolume(double volume) => _flutterTts.setVolume(volume);

  @override
  Future<dynamic> setPitch(double pitch) => _flutterTts.setPitch(pitch);

  @override
  Future<dynamic> speak(String text) => _flutterTts.speak(text);

  @override
  Future<dynamic> stop() => _flutterTts.stop();
}

class HandwritingFeedbackSpeechService
    implements HandwritingFeedbackSpeechClient {
  HandwritingFeedbackSpeechService({
    HandwritingTextToSpeechEngine? engine,
    Future<bool> Function(String)? hasRecording,
    AudioPlayer Function()? createPlayer,
  })  : _engine = engine ?? FlutterHandwritingTextToSpeechEngine(),
        _hasRecording = hasRecording ?? _bundledRecording,
        _createPlayer = createPlayer ?? AudioPlayer.new;

  static const String language = 'en-US';
  static const double speechRate = 0.45;
  static const double volume = 0.8;
  static const double pitch = 1.0;
  final HandwritingTextToSpeechEngine _engine;
  final Future<bool> Function(String) _hasRecording;
  final AudioPlayer Function() _createPlayer;
  AudioPlayer? _player;
  Future<void> _pending = Future.value();
  var _requestToken = 0;
  var _disposed = false;
  var _speaking = false;

  @override
  Future<void> speak(
      HandwritingFeedback feedback, HandwritingLanguage language) {
    if (_disposed) return Future.value();
    final token = ++_requestToken;
    final interrupt = _speaking ? _stopEngine() : Future<void>.value();
    _pending = _pending.then((_) async {
      await interrupt;
      await _speak(feedback, language, token);
    });
    return _pending;
  }

  bool _active(int token) => !_disposed && token == _requestToken;

  Future<void> _speak(HandwritingFeedback feedback,
      HandwritingLanguage language, int token) async {
    if (!_active(token)) return;
    final sinhala = language == HandwritingLanguage.sinhala;
    final locale =
        sinhala ? 'si-LK' : HandwritingFeedbackSpeechService.language;
    await _stopRecording();
    if (!_active(token)) return;
    if (await _playRecording(feedback.audioAsset(language), token)) return;
    try {
      await _engine.stop();
      if (!_active(token)) return;
      final initialized = await _engine.setLanguage(locale);
      if (initialized == 0 ||
          initialized == false ||
          !await _engine.isLanguageAvailable(locale)) {
        throw StateError('No usable $locale voice on the current engine.');
      }
      await _engine.setSpeechRate(speechRate);
      await _engine.setVolume(volume);
      await _engine.setPitch(pitch);
      if (!_active(token)) return;
      _speaking = true;
      final result = await _engine
          .speak(feedback.text(language))
          .timeout(const Duration(seconds: 10));
      if (!_active(token)) return;
      if (result != 0 && result != false) return;
      throw StateError('The $locale engine rejected the utterance.');
    } catch (error, stackTrace) {
      _debugLog(
          'Could not speak ${feedback.name} in $locale.', error, stackTrace);
      if (error is TimeoutException) await _stopEngine();
    } finally {
      _speaking = false;
    }
  }

  Future<bool> _playRecording(String asset, int token) async {
    try {
      if (!await _hasRecording(asset) || !_active(token)) return false;
      final player = _player ??= _createPlayer();
      await player.setAsset(asset);
      await player.setVolume(volume);
      if (!_active(token)) return true;
      unawaited(player.play().catchError((Object error, StackTrace stack) {
        _debugLog('Could not play $asset.', error, stack);
      }));
      return true;
    } catch (error, stackTrace) {
      _debugLog('Could not prepare $asset.', error, stackTrace);
      return false;
    }
  }

  static Future<bool> _bundledRecording(String asset) async =>
      (await AssetManifest.loadFromAssetBundle(rootBundle))
          .getAssetVariants(asset) !=
      null;

  @override
  Future<void> stop() async {
    _requestToken++;
    await _stopRecording();
    if (_speaking) await _stopEngine();
  }

  Future<void> _stopRecording() async {
    try {
      await _player?.stop();
    } catch (error, stackTrace) {
      _debugLog('Could not stop handwriting recording.', error, stackTrace);
    }
  }

  Future<void> _stopEngine() async {
    try {
      await _engine.stop();
    } catch (error, stackTrace) {
      _debugLog('Could not stop handwriting feedback.', error, stackTrace);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _player?.dispose();
  }

  void _debugLog(String message, Object error, StackTrace stackTrace) {
    if (!kDebugMode) return;
    debugPrint('[Handwriting speech] $message Error: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
