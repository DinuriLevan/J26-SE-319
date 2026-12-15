import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:path_provider/path_provider.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../profile/providers/profile_providers.dart';
import '../parent/handwriting_progress.dart';

import '../models/character_stroke_definition.dart';
import '../services/handwriting_feedback.dart';
import '../services/handwriting_classifier.dart';
import '../services/handwriting_debug_config.dart';
import '../services/handwriting_feedback_speech_service.dart';
import '../services/handwriting_formation_validator.dart';
import '../services/handwriting_guideline_validator.dart';
import '../services/handwriting_stroke_validator.dart';
import '../services/handwriting_image_preprocessor.dart';
import '../services/sinhala_recognition.dart';
import '../widgets/handwriting_guideline_painter.dart';
import 'english_handwriting_result_screen.dart';

class HandwritingPracticeScreen extends StatefulWidget {
  const HandwritingPracticeScreen({
    super.key,
    required this.character,
    required this.modelType,
    this.classifier,
    this.formationValidator,
    this.feedbackSpeechService,
  });

  final String character;
  final HandwritingModelType modelType;
  final HandwritingClassifierClient? classifier;
  final HandwritingFormationValidatorClient? formationValidator;
  final HandwritingFeedbackSpeechClient? feedbackSpeechService;

  @override
  State<HandwritingPracticeScreen> createState() =>
      _HandwritingPracticeScreenState();
}

class _HandwritingPracticeScreenState extends State<HandwritingPracticeScreen> {
  final List<List<Offset>> _penStrokes = [];
  int? _drawingPointer;
  final Set<int> _ignoredPointers = {};
  final GlobalKey _canvasKey = GlobalKey();
  final HandwritingImagePreprocessor _preprocessor =
      const HandwritingImagePreprocessor();

  late final HandwritingClassifierClient _classifier;
  late final HandwritingFormationValidatorClient _formationValidator;
  late final bool _ownsClassifier;
  late final HandwritingFeedbackSpeechClient _speech;
  String? _errorMessage;
  HandwritingLanguage get _language =>
      widget.modelType == HandwritingModelType.sinhala
          ? HandwritingLanguage.sinhala
          : HandwritingLanguage.english;
  bool _isSubmitting = false;

  HandwritingGuidelineLayout get _guidelineLayout => switch (widget.modelType) {
        HandwritingModelType.englishUppercase =>
          HandwritingGuidelineLayout.uppercase,
        HandwritingModelType.englishLowercase =>
          HandwritingGuidelineLayout.lowercase,
        HandwritingModelType.sinhala => HandwritingGuidelineLayout.sinhala,
      };

  @override
  void initState() {
    super.initState();
    _speech =
        widget.feedbackSpeechService ?? HandwritingFeedbackSpeechService();
    _ownsClassifier = widget.classifier == null;
    _classifier = widget.classifier ?? HandwritingClassifier();
    _formationValidator =
        widget.formationValidator ?? const HandwritingFormationValidator();
  }

  @override
  void dispose() {
    if (_ownsClassifier) _classifier.dispose();
    if (widget.feedbackSpeechService == null) {
      unawaited(_speech.dispose());
    } else {
      unawaited(_speech.stop());
    }
    super.dispose();
  }

  void _startStroke(PointerDownEvent event) {
    if (_isSubmitting) return;
    if (_drawingPointer != null || (event.buttons & kPrimaryButton) == 0) {
      _ignoredPointers.add(event.pointer);
      return;
    }
    setState(() {
      _drawingPointer = event.pointer;
      _errorMessage = null;
      _penStrokes.add([event.localPosition]);
    });
  }

  void _continueStroke(PointerMoveEvent event) {
    if (event.pointer != _drawingPointer) return;
    setState(() => _penStrokes.last.add(event.localPosition));
  }

  void _finishStroke(PointerEvent event) {
    _ignoredPointers.remove(event.pointer);
    if (event.pointer != _drawingPointer) return;
    setState(() {
      _drawingPointer = null;
      if (event is PointerCancelEvent) {
        _penStrokes.removeLast();
      } else if (_penStrokes.last.last != event.localPosition) {
        _penStrokes.last.add(event.localPosition);
      } else if (_penStrokes.last.length == 1 &&
          !const {'i', 'j'}.contains(widget.character)) {
        _penStrokes.removeLast();
      }
    });
  }

  @override
  void didUpdateWidget(covariant HandwritingPracticeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.character != oldWidget.character ||
        widget.modelType != oldWidget.modelType) {
      _drawingPointer = null;
      _ignoredPointers.clear();
      _penStrokes.clear();
      _errorMessage = null;
      unawaited(_speech.stop());
    }
  }

  void _clear() {
    if (_isSubmitting) return;
    setState(() {
      _drawingPointer = null;
      _penStrokes.clear();
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting ||
        _drawingPointer != null ||
        _ignoredPointers.isNotEmpty) {
      return;
    }
    if (_penStrokes.isEmpty) {
      final message = HandwritingFeedback.blank.text(_language);
      unawaited(_speech.speak(HandwritingFeedback.blank, _language));
      setState(() => _errorMessage = message);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(message,
                style: TextStyle(
                    fontFamily: _language == HandwritingLanguage.sinhala
                        ? 'NotoSansSinhala'
                        : null))));
      return;
    }
    ProviderContainer? container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } catch (_) {}
    final learnerId = container?.read(activeChildIdProvider);
    final attemptId = const Uuid().v4();
    final submittedAt = DateTime.now().toUtc();

    unawaited(_speech.stop());
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final canvasBox = _canvasKey.currentContext?.findRenderObject();
      if (canvasBox is! RenderBox || !canvasBox.hasSize) {
        throw StateError('The handwriting canvas is not available.');
      }
      final handwriting = await _preprocessor.preprocessStrokes(
        strokes: _penStrokes,
        sourceSize: canvasBox.size,
        outputStrokeWidth: widget.modelType.modelInputStrokeWidth,
      );
      if (HandwritingDebugConfig.enabled) {
        await _exportDebugImage(handwriting);
      }
      var prediction = await _classifier.predict(
        modelType: widget.modelType,
        handwriting: handwriting,
        expectedCharacter: widget.character,
      );
      final formation = _formationValidator.validate(
        target: widget.character,
        language: widget.modelType == HandwritingModelType.sinhala
            ? HandwritingLanguage.sinhala
            : HandwritingLanguage.english,
        strokes: _penStrokes,
        sourceSize: canvasBox.size,
      );
      if (widget.modelType == HandwritingModelType.englishUppercase &&
          widget.character == 'S' &&
          prediction.character == 'S' &&
          prediction.confidence < HandwritingClassifier.confidenceThreshold &&
          formation.formationCorrect) {
        final alternate =
            await _preprocessor.resampleNarrowS(_penStrokes, canvasBox.size);
        if (alternate != null) {
          final second = await _classifier.predict(
              modelType: widget.modelType,
              handwriting: alternate,
              expectedCharacter: widget.character);
          if (second.character == prediction.character &&
              second.confidence > prediction.confidence) {
            prediction = second;
            if (HandwritingDebugConfig.enabled) {
              await _exportDebugImage(alternate);
            }
          }
        }
      }
      if (mounted &&
          widget.modelType == HandwritingModelType.sinhala &&
          formation.formationCorrect) {
        final retry = await retrySinhalaRead(
            first: prediction,
            strokes: _penStrokes,
            size: canvasBox.size,
            classifier: _classifier,
            expectedCharacter: widget.character);
        if (retry != null) {
          prediction = retry.prediction;
          if (HandwritingDebugConfig.enabled) {
            await _exportDebugImage(retry.image);
          }
        }
      }
      final confidenceAccepted =
          prediction.confidence >= HandwritingClassifier.confidenceThreshold;
      final recognitionCorrect =
          prediction.character == widget.character && confidenceAccepted;
      final existingCorrect = formation.finalCorrect(
        recognitionCorrect: recognitionCorrect,
      );
      final guideline = const HandwritingGuidelineValidator().validate(
        target: widget.character,
        layout: _guidelineLayout,
        canvasSize: canvasBox.size,
        strokes: _penStrokes,
      );
      final strokeResult = const HandwritingStrokeValidator().validate(
        target: widget.character,
        language: _language,
        strokes: _penStrokes,
      );
      final finalCorrect =
          existingCorrect && guideline.isValid && strokeResult.isValid;
      if (learnerId != null) {
        String assessed(bool value) => value ? 'passed' : 'failed';
        final statuses = <String, String>{
          'Recognition': assessed(recognitionCorrect),
          'Formation': formation.enforceShape
              ? assessed(formation.shapeCorrect)
              : 'notEvaluated',
          'Orientation': formation.orientationEvaluated
              ? assessed(formation.orientationCorrect)
              : 'notEvaluated',
          'Guidelines': existingCorrect &&
                  !guideline.diagnostics.contains('verification=pending')
              ? assessed(guideline.isValid)
              : 'notEvaluated',
          'Stroke count': existingCorrect && guideline.isValid
              ? strokeResult.countStatus.name
              : 'notEvaluated',
          'Stroke order': existingCorrect && guideline.isValid
              ? strokeResult.orderStatus.name
              : 'notEvaluated',
        };
        final reason = finalCorrect
            ? 'Correct'
            : statuses.entries
                    .where((e) => e.value == 'failed')
                    .map((e) => e.key)
                    .firstOrNull ??
                'Other formation';
        final labels = widget.modelType == HandwritingModelType.sinhala
            ? learningLetters('sinhala')
            : learningLetters(widget.modelType.name);
        // rawScores are in model label order, so target confidence is omitted
        // unless an explicitly mapped target score is available.
        try {
          await container!
              .read(handwritingProgressStoreProvider)
              .record(learnerId, {
            'id': attemptId,
            'timestamp': submittedAt.toIso8601String(),
            'category': widget.modelType.name,
            'target': widget.character,
            'predicted': prediction.character,
            'correct': finalCorrect,
            'confidence': prediction.confidence,
            'skills': statuses,
            'reason': reason,
            'guidelineReason': guideline.issue?.name,
            'physical': strokeResult.physicalCount,
            'logical': strokeResult.logicalCount,
            'expected': strokeResult.rule?.expectedCounts.toList(),
            'alternative':
                strokeResult.physicalCount != strokeResult.logicalCount,
            'ruleVersion': 'pp2-1',
            'supported': labels.contains(widget.character),
          });
        } catch (error) {
          debugPrint('[Handwriting progress] Could not save attempt: $error');
        }
      }
      final issue = guideline.issue;
      final correction = !existingCorrect
          ? null
          : issue != null
              ? HandwritingFeedback.fromIssue(issue)
              : switch (strokeResult.issue) {
                  StrokeIssue.count => HandwritingFeedback.strokeCount,
                  StrokeIssue.order => HandwritingFeedback.strokeOrder,
                  StrokeIssue.missing => HandwritingFeedback.missingStroke,
                  StrokeIssue.extra => HandwritingFeedback.extraStroke,
                  null => null,
                };
      assert(() {
        if (HandwritingDebugConfig.enabled) {
          final unicode = widget.character.runes
              .map((r) => 'U+${r.toRadixString(16).toUpperCase()}')
              .join(' ');
          debugPrint('[Handwriting guidelines] target=${widget.character} '
              '$unicode predicted=${prediction.character} confidence=${prediction.confidence} '
              'formation=${formation.formationCorrect} orientation=${formation.orientationCorrect} '
              'valid=${guideline.isValid} final=$finalCorrect ${guideline.diagnostics}');
          debugPrint(
              '[Handwriting strokes] target=${widget.character} $unicode '
              'category=${widget.modelType.name} predicted=${prediction.character} '
              'recognition=$recognitionCorrect formation=${formation.formationCorrect} '
              'guidelines=${guideline.isValid} final=$finalCorrect '
              'feedback=${correction?.name} ${strokeResult.diagnostics}');
        }
        return true;
      }());
      if (HandwritingDebugConfig.enabled) {
        final structure = formation.structure;
        if (widget.modelType == HandwritingModelType.sinhala) {
          final reasons = <String>[
            if (prediction.character != widget.character) 'CNN_CLASS_MISMATCH',
            if (!confidenceAccepted) 'LOW_CONFIDENCE',
            if (formation.orientationEvaluated && !formation.orientationCorrect)
              formation.orientationState == 'MIRRORED'
                  ? 'MIRRORED_CHARACTER'
                  : 'ORIENTATION_MISMATCH',
            if (formation.enforceStrokeCount &&
                formation.strokeCountCorrect == false)
              'STROKE_COUNT_MISMATCH',
            if (formation.enforceStrokeOrder &&
                formation.strokeOrderCorrect == false)
              'STROKE_ORDER_MISMATCH',
            if (formation.enforceStrokeDirection &&
                formation.strokeDirectionCorrect == false)
              'STROKE_DIRECTION_MISMATCH',
            if (formation.enforceShape && !formation.shapeCorrect)
              switch (formation.failureReason) {
                'shape-mismatch' => 'SHAPE_MISMATCH',
                'mirrored' => 'MIRRORED_CHARACTER',
                _ => 'STRUCTURAL_MISMATCH',
              },
          ];
          String unicode(String value) => value.runes
              .map((r) =>
                  'U+${r.toRadixString(16).padLeft(4, '0').toUpperCase()}')
              .join(' ');
          final strokeCountAccepted = formation.enforceStrokeCount
              ? '${formation.strokeCountCorrect ?? false}'
              : 'not-enforced';
          final orientationCorrect = formation.orientationEvaluated
              ? '${formation.orientationCorrect}'
              : 'not-evaluated';
          final topFive = prediction.topPredictions
              .map((score) =>
                  '${score.character}=${(score.confidence * 100).toStringAsFixed(2)}%')
              .join(', ');
          debugPrint('========== SINHALA HANDWRITING DEBUG ==========\n'
              'TargetCharacter=${widget.character}\n'
              'TargetUnicode=${unicode(widget.character)}\n'
              'PredictedCharacter=${prediction.character}\n'
              'PredictedUnicode=${unicode(prediction.character)}\n'
              'PredictedClassIndex=${prediction.predictedIndex}\n'
              'CNNConfidence=${prediction.confidence}\n'
              'ConfidenceThreshold=${HandwritingClassifier.confidenceThreshold}\n'
              'Top5Predictions=$topFive\n'
              'RawStrokeCount=${_penStrokes.length}\n'
              'ExpectedStrokeCount=${formation.expectedStrokeCount ?? 'not-evaluated'}\n'
              'StrokeCountAccepted=$strokeCountAccepted\n'
              'StrokeOrderMatched=${formation.strokeOrderCorrect ?? 'not-evaluated'}\n'
              'DirectionScore=${formation.directionScore}\n'
              'ShapeSimilarity=${formation.shapeSimilarity}\n'
              'MirroredSimilarity=${formation.mirroredFormationSimilarity}\n'
              'OrientationCorrect=$orientationCorrect\n'
              'StructuralValidationPassed=${formation.shapeCorrect}\n'
              'FormationCorrect=${formation.formationCorrect}\n'
              'RecognitionCorrect=$recognitionCorrect\n'
              'ConfidenceAccepted=$confidenceAccepted\n'
              'RejectionReason=${reasons.isEmpty ? 'none' : reasons.join(',')}\n'
              'FinalCorrect=$finalCorrect\n'
              '===============================================');
        }
        if (structure != null) {
          final reasons = [
            if (prediction.character != widget.character) 'different-character',
            if (!confidenceAccepted) 'low-confidence',
            if (formation.failureReason != null) formation.failureReason!,
          ];
          debugPrint('[Handwriting] TargetCharacter=${widget.character} '
              'PredictedCharacter=${prediction.character} CNNConfidence=${prediction.confidence} '
              'RecognitionCorrect=$recognitionCorrect ConfidenceAccepted=$confidenceAccepted '
              'RawStrokeCount=${_penStrokes.length} DetectedStructuralStrokeCount=${structure.parts} '
              'StrokeOrderMatched=${formation.strokeOrderCorrect} ShapeSimilarity=${formation.shapeSimilarity} '
              'MirroredSimilarity=${formation.mirroredFormationSimilarity} OrientationCorrect=${formation.orientationCorrect} '
              'FormationCorrect=${formation.formationCorrect} DetectedExtraStrokes=${structure.extra} '
              'ExtraStrokeValidationPassed=${!structure.extra} RejectionReason=${reasons.isEmpty ? 'none' : reasons.join(',')} FinalCorrect=$finalCorrect');
        }
        debugPrint(
          '[HandwritingFormation] Target=${widget.character} '
          'Prediction=${prediction.character} '
          'Confidence=${prediction.confidence.toStringAsFixed(4)} '
          'RecognitionCorrect=$recognitionCorrect '
          'OrientationPolicy=${formation.orientationPolicy} '
          'OrientationState=${formation.orientationState} '
          'OrientationEvaluated=${formation.orientationEvaluated} '
          'OrientationCorrect=${formation.orientationCorrect} '
          'StrokeDirectionCorrect=${formation.strokeDirectionCorrect} '
          'StrokeCountCorrect=${formation.strokeCountCorrect} '
          'StrokeOrderCorrect=${formation.strokeOrderCorrect} '
          'ShapeCorrect=${formation.shapeCorrect} '
          'DetectedMainDiagonals=${formation.detectedMainDiagonals ?? 'not evaluated'} '
          'DetectedBottomVertex=${formation.detectedBottomVertex ?? 'not evaluated'} '
          'DetectedTopHorizontalStroke=${formation.detectedTopHorizontalStroke ?? 'not evaluated'} '
          'StrokeCount=${formation.actualStrokeCount} '
          'ExpectedStrokeCount=${formation.expectedStrokeCount ?? 'not evaluated'} '
          'NormalizedBounds=${formation.normalizedBounds} '
          'CorrectFormationSimilarity='
          '${formation.correctFormationSimilarity.toStringAsFixed(4)} '
          'MirroredFormationSimilarity='
          '${formation.mirroredFormationSimilarity.toStringAsFixed(4)} '
          'StartEndScore=${formation.startEndScore.toStringAsFixed(4)} '
          'DirectionScore=${formation.directionScore.toStringAsFixed(4)} '
          'StrokeOrderScore=${formation.strokeOrderScore.toStringAsFixed(4)} '
          'OrientationScore=${formation.orientationScore.toStringAsFixed(4)} '
          'ShapeSimilarity=${formation.shapeSimilarity.toStringAsFixed(4)} '
          'MatchedValidVariant=${formation.matchedValidVariant ?? 'none'} '
          'MatchedQVariant=${widget.character == 'q' ? formation.matchedValidVariant ?? 'none' : 'not evaluated'} '
          'FormationCorrect=${formation.formationCorrect} '
          'FinalCorrect=$finalCorrect '
          'FailureReason=${formation.failureReason ?? 'none'}',
        );
      }
      if (!mounted) return;
      final action =
          await Navigator.of(context).push<EnglishHandwritingResultAction>(
        MaterialPageRoute<EnglishHandwritingResultAction>(
          builder: (_) => EnglishHandwritingResultScreen(
            isCorrect: finalCorrect,
            language: _language,
            guidelineFeedback: correction,
            feedbackSpeechService: _speech,
          ),
        ),
      );
      if (!mounted) return;
      if (action == EnglishHandwritingResultAction.nextLetter ||
          action == EnglishHandwritingResultAction.backToLetters) {
        Navigator.of(context).pop(action);
        return;
      }
      _resetAfterResult();
    } on HandwritingPreprocessingException catch (error, stackTrace) {
      debugPrint('[Handwriting] Canvas preprocessing failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() => _errorMessage = _language == HandwritingLanguage.sinhala
            ? HandwritingFeedback.retry.sinhala
            : error.userMessage);
      }
    } on HandwritingClassifierException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = _language == HandwritingLanguage.sinhala
            ? HandwritingFeedback.retry.sinhala
            : error.message);
      }
    } catch (error, stackTrace) {
      debugPrint('[Handwriting] Submit failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(
          () => _errorMessage = _language == HandwritingLanguage.sinhala
              ? HandwritingFeedback.retry.sinhala
              : 'We couldn’t check that writing. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _exportDebugImage(
    PreprocessedHandwriting handwriting,
  ) async {
    final image = await _preprocessor.createDebugImage(handwriting);
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) {
        throw StateError('Could not encode the model input as PNG.');
      }
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}${Platform.pathSeparator}'
        'handwriting_input_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        flush: true,
      );
      debugPrint(
        '[Handwriting debug] ExactModelInputPng=${file.path} '
        'Dimensions=${handwriting.width}x${handwriting.height}',
      );
    } finally {
      image.dispose();
    }
  }

  void _resetAfterResult() {
    setState(() {
      _penStrokes.clear();
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorMessage = _errorMessage;

    return Scaffold(
      appBar: AppBar(title: const Text('Practice Time!')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                'Write ${widget.character}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Use your finger to write the letter.',
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.3,
                        ),
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Listener(
                      key: const ValueKey('handwriting-practice-canvas'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _startStroke,
                      onPointerMove: _continueStroke,
                      onPointerUp: _finishStroke,
                      onPointerCancel: _finishStroke,
                      child: RuledHandwritingBackground(
                        layout: _guidelineLayout,
                        child: RepaintBoundary(
                          key: _canvasKey,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(
                                painter: _PracticePainter(
                                  penStrokes: _penStrokes,
                                  inkColor: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Reserve the feedback area so showing a result cannot resize the
              // canvas and move its guidelines (or existing stroke coordinates).
              SizedBox(
                height: 92,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: errorMessage != null
                        ? _PracticeMessage(
                            key: const ValueKey('prediction-error'),
                            message: errorMessage,
                            language: _language,
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
              Column(
                children: [
                  OutlinedButton.icon(
                    onPressed:
                        _penStrokes.isEmpty || _isSubmitting ? null : _clear,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Clear and Try Again'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    key: const ValueKey('handwriting-submit'),
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(_isSubmitting ? 'Checking…' : 'Submit'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PracticeMessage extends StatelessWidget {
  const _PracticeMessage(
      {super.key, required this.message, required this.language});

  final String message;
  final HandwritingLanguage language;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontFamily: language == HandwritingLanguage.sinhala
                    ? 'NotoSansSinhala'
                    : null,
              ),
        ),
      ),
    );
  }
}

class _PracticePainter extends CustomPainter {
  const _PracticePainter({
    required this.penStrokes,
    required this.inkColor,
  });

  final List<List<Offset>> penStrokes;
  final Color inkColor;
  static const double strokeWidth = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final inkPaint = Paint()
      ..color = inkColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final points in penStrokes) {
      if (points.length == 1) {
        canvas.drawCircle(points.first, inkPaint.strokeWidth / 2, inkPaint);
        continue;
      }
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, inkPaint);
    }
  }

  @override
  bool shouldRepaint(_PracticePainter oldDelegate) => true;
}
