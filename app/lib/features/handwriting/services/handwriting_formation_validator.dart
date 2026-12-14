import 'dart:math' as math;
import 'dart:ui';

import '../data/character_stroke_repository.dart';
import '../data/english_lowercase_formation_policies.dart';
import '../data/english_uppercase_formation_policies.dart';
import '../models/character_stroke_definition.dart';
import '../models/formation_validation_policy.dart';
import 'letter_structure.dart';

class FormationValidationResult {
  const FormationValidationResult({
    required this.orientationEvaluated,
    required this.orientationCorrect,
    required this.strokeCountCorrect,
    required this.strokeOrderCorrect,
    required this.similarityScore,
    required this.feedback,
    required this.actualStrokeCount,
    required this.expectedStrokeCount,
    required this.normalizedBounds,
    this.correctFormationSimilarity = 0,
    this.mirroredFormationSimilarity = 0,
    this.orientationScore = 0,
    this.directionScore = 0,
    this.startEndScore = 0,
    this.strokeOrderScore = 0,
    this.shapeSimilarity = 0,
    this.strokeDirectionCorrect,
    this.shapeCorrect = true,
    this.orientationPolicy = 'not-evaluated',
    this.orientationState = 'NOT_EVALUATED',
    this.matchedValidVariant,
    this.failureReason,
    this.enforceStrokeDirection = false,
    this.enforceStrokeOrder = false,
    this.enforceStrokeCount = false,
    this.enforceShape = false,
    this.detectedMainDiagonals,
    this.detectedBottomVertex,
    this.detectedTopHorizontalStroke,
    this.structure,
  });

  final bool orientationEvaluated;
  final bool orientationCorrect;

  /// Null means that this validator did not evaluate that formation property.
  final bool? strokeCountCorrect;
  final bool? strokeOrderCorrect;
  final double similarityScore;
  final String? feedback;
  final int actualStrokeCount;
  final int? expectedStrokeCount;
  final Rect normalizedBounds;
  final double correctFormationSimilarity;
  final double mirroredFormationSimilarity;
  final double orientationScore;
  final double directionScore;
  final double startEndScore;
  final double strokeOrderScore;
  final double shapeSimilarity;
  final bool? strokeDirectionCorrect;
  final bool shapeCorrect;
  final String orientationPolicy;
  final String orientationState;
  final String? matchedValidVariant;
  final String? failureReason;
  final bool enforceStrokeDirection;
  final bool enforceStrokeOrder;
  final bool enforceStrokeCount;
  final bool enforceShape;
  final bool? detectedMainDiagonals;
  final bool? detectedBottomVertex;
  final bool? detectedTopHorizontalStroke;
  final LetterStructure? structure;

  bool get formationCorrect {
    if (orientationEvaluated && !orientationCorrect) return false;
    if (enforceStrokeDirection && !(strokeDirectionCorrect ?? true)) {
      return false;
    }
    if (enforceStrokeOrder && !(strokeOrderCorrect ?? true)) return false;
    if (enforceStrokeCount && !(strokeCountCorrect ?? true)) return false;
    if (enforceShape && !shapeCorrect) return false;
    return true;
  }

  bool finalCorrect({required bool recognitionCorrect}) =>
      recognitionCorrect && formationCorrect;
}

abstract interface class HandwritingFormationValidatorClient {
  FormationValidationResult validate({
    required String target,
    required HandwritingLanguage language,
    required List<List<Offset>> strokes,
    required Size sourceSize,
  });
}

/// Validates how a supported character was formed independently of CNN scores.
///
/// The comparison uses the existing demonstration path as the reference. The
/// child's normalized geometry is compared with both that reference and its
/// horizontal mirror. No coordinate is flipped while normalizing child input.
class HandwritingFormationValidator
    implements HandwritingFormationValidatorClient {
  const HandwritingFormationValidator();

  /// A mirrored score must win by this much before the child is rejected.
  /// Small/noisy differences are deliberately treated as inconclusive.
  static const double mirrorSimilarityMargin = 0.010;
  static const double _geometryDistinguishability = 0.035;
  static const double _orderedDistinguishability = 0.055;
  static const double _tangentWeight = 0.18;
  static const double _startEndTolerance = 0.34;
  static const double _minimumStartEndScore = 0.55;
  static const double _minimumDirectionScore = 0.45;
  static const double _minimumStrokeOrderScore = 0.50;
  static const double _minimumOrientationScore = 0.58;
  static const double _componentMirrorMargin = 0.04;
  static const int _samplesPerStroke = 72;
  static const double uppercaseMirrorDistanceMargin = 0.012;
  static const double lowercaseMirrorDistanceMargin = 0.018;
  static const double _uppercaseShapeDistanceLimit = 0.075;

  @override
  FormationValidationResult validate({
    required String target,
    required HandwritingLanguage language,
    required List<List<Offset>> strokes,
    required Size sourceSize,
  }) {
    final child = _normalize(strokes);
    final definition = CharacterStrokeRepository.find(
      character: target,
      language: language,
    );
    if (language == HandwritingLanguage.sinhala && definition != null) {
      return _validateSinhala(child, definition);
    }
    final shouldEvaluate =
        language == HandwritingLanguage.english && definition != null;

    if (!shouldEvaluate || child.strokes.isEmpty) {
      return FormationValidationResult(
        orientationEvaluated: shouldEvaluate,
        orientationCorrect: !shouldEvaluate,
        strokeCountCorrect: definition == null
            ? null
            : child.strokes.length == definition.strokes.length,
        strokeOrderCorrect: null,
        similarityScore: 0,
        feedback: shouldEvaluate
            ? 'Good try! Check the direction of the letter.'
            : null,
        actualStrokeCount: child.strokes.length,
        expectedStrokeCount: definition?.strokes.length,
        normalizedBounds: child.bounds,
      );
    }

    final expected = _normalize(_sampleDefinition(definition, sourceSize));
    final uppercasePolicy = _uppercasePolicy(target, language);
    if (uppercasePolicy != null) {
      return _validateUppercase(
        target: target,
        child: child,
        expected: expected,
        policy: uppercasePolicy,
      );
    }
    final lowercasePolicy = _lowercasePolicy(target, language);
    if (lowercasePolicy != null) {
      return _validateLowercase(
        target: target,
        child: child,
        expected: expected,
        policy: lowercasePolicy,
      );
    }

    final mirroredExpectedStrokes = expected.strokes
        .map(
          (stroke) => stroke
              .map((point) => Offset(1 - point.dx, point.dy))
              .toList(growable: false),
        )
        .toList(growable: false);
    final expectedDistance = _structuralDistance(
      child.strokes,
      expected.strokes,
    );
    final mirroredDistance = _structuralDistance(
      child.strokes,
      mirroredExpectedStrokes,
    );
    final referenceGeometrySeparation =
        _structuralDistance(expected.strokes, mirroredExpectedStrokes);
    final geometryIsDistinguishable =
        referenceGeometrySeparation >= _geometryDistinguishability;

    final orderedComparisonAvailable =
        child.strokes.length == expected.strokes.length;
    final referenceOrderedSeparation = _orderedDistance(
      expected.strokes,
      mirroredExpectedStrokes,
    );
    final orderedFormationIsDistinguishable = orderedComparisonAvailable &&
        referenceOrderedSeparation >= _orderedDistinguishability;

    var correctSimilarity = _distanceToSimilarity(expectedDistance);
    var mirroredSimilarity = _distanceToSimilarity(mirroredDistance);
    if (!geometryIsDistinguishable && orderedFormationIsDistinguishable) {
      final orderedCorrect = _distanceToSimilarity(
        _orderedDistance(child.strokes, expected.strokes),
      );
      final orderedMirrored = _distanceToSimilarity(
        _orderedDistance(child.strokes, mirroredExpectedStrokes),
      );
      correctSimilarity = orderedCorrect;
      mirroredSimilarity = orderedMirrored;
    }

    final correctSignals = orderedComparisonAvailable
        ? _strokeSignals(child.strokes, expected.strokes)
        : null;
    final mirroredSignals = orderedComparisonAvailable
        ? _strokeSignals(child.strokes, mirroredExpectedStrokes)
        : null;
    final startEndScore = correctSignals?.startEndScore ?? 0;
    final directionScore = correctSignals?.directionScore ?? 0;
    final strokeOrderScore = correctSignals?.strokeOrderScore ?? 0;
    final orientationScore = correctSignals == null
        ? correctSimilarity
        : correctSimilarity * 0.30 +
            startEndScore * 0.30 +
            directionScore * 0.20 +
            strokeOrderScore * 0.20;

    final componentMirrorWins = correctSignals != null &&
        mirroredSignals != null &&
        mirroredSignals.combinedScore - correctSignals.combinedScore >=
            _componentMirrorMargin;
    final componentChecksPass = correctSignals == null ||
        (startEndScore >= _minimumStartEndScore &&
            (!correctSignals.directionEvaluated ||
                directionScore >= _minimumDirectionScore) &&
            strokeOrderScore >= _minimumStrokeOrderScore &&
            orientationScore >= _minimumOrientationScore);

    final orientationEvaluated =
        geometryIsDistinguishable || orderedFormationIsDistinguishable;
    final mirrorShapePasses =
        mirroredSimilarity - correctSimilarity < mirrorSimilarityMargin;
    final orientationCorrect = !orientationEvaluated ||
        (mirrorShapePasses && !componentMirrorWins && componentChecksPass);

    return FormationValidationResult(
      orientationEvaluated: orientationEvaluated,
      orientationCorrect: orientationCorrect,
      strokeCountCorrect: orderedComparisonAvailable,
      strokeOrderCorrect: correctSignals == null
          ? null
          : strokeOrderScore >= _minimumStrokeOrderScore,
      similarityScore: correctSimilarity,
      feedback: orientationCorrect
          ? null
          : 'Good try! Check the direction of the letter.',
      actualStrokeCount: child.strokes.length,
      expectedStrokeCount: definition.strokes.length,
      normalizedBounds: child.bounds,
      correctFormationSimilarity: correctSimilarity,
      mirroredFormationSimilarity: mirroredSimilarity,
      orientationScore: orientationScore,
      directionScore: directionScore,
      startEndScore: startEndScore,
      strokeOrderScore: strokeOrderScore,
      shapeSimilarity: correctSimilarity,
      strokeDirectionCorrect: correctSignals == null ||
          !correctSignals.directionEvaluated ||
          directionScore >= _minimumDirectionScore,
      shapeCorrect: true,
      orientationPolicy: 'legacy-reference-and-stroke-metadata',
      orientationState: orientationCorrect ? 'CORRECT' : 'MIRRORED',
      failureReason: orientationCorrect ? null : 'legacy-component-check',
      enforceStrokeDirection: true,
      enforceStrokeOrder: true,
      enforceStrokeCount: true,
    );
  }

  FormationValidationPolicy? _uppercasePolicy(
    String target,
    HandwritingLanguage language,
  ) {
    if (language != HandwritingLanguage.english || target.length != 1) {
      return null;
    }
    return englishUppercaseFormationPolicies[target];
  }

  FormationValidationPolicy? _lowercasePolicy(
    String target,
    HandwritingLanguage language,
  ) {
    if (language != HandwritingLanguage.english || target.length != 1) {
      return null;
    }
    return englishLowercaseFormationPolicies[target];
  }

  FormationValidationResult _validateUppercase({
    required String target,
    required _NormalizedStrokes child,
    required _NormalizedStrokes expected,
    required FormationValidationPolicy policy,
  }) {
    final variants = _uppercaseReferenceVariants(target, expected.strokes);
    final correctMatch = _bestReferenceMatch(
      child.strokes,
      variants,
      useStrokeCorrespondence: policy.useStrokeCorrespondenceForOrientation,
    );
    final mirroredVariants = variants
        .map(
          (variant) => _ReferenceVariant(
            variant.name,
            _mirrorStrokes(variant.strokes),
          ),
        )
        .toList(growable: false);
    final mirroredMatch = _bestReferenceMatch(
      child.strokes,
      mirroredVariants,
      useStrokeCorrespondence: policy.useStrokeCorrespondenceForOrientation,
    );

    final structure = LetterStructure.evaluate(target, child.strokes);
    final mirrored = structure?.mirrored ??
        (policy.validateOrientation &&
            mirroredMatch.distance + uppercaseMirrorDistanceMargin <
                correctMatch.distance);
    final orientationCorrect = !mirrored;
    final orientationState = !policy.validateOrientation
        ? 'AMBIGUOUS'
        : mirrored
            ? 'MIRRORED'
            : structure != null ||
                    correctMatch.distance + uppercaseMirrorDistanceMargin <
                        mirroredMatch.distance
                ? 'CORRECT'
                : 'AMBIGUOUS';
    final vStructure = target == 'V'
        ? _evaluateUppercaseVStructure(child.strokes, child.bounds)
        : null;
    final shapeCorrect = structure != null
        ? structure.failure == null
        : vStructure?.shapeCorrect ??
            correctMatch.distance <= _uppercaseShapeDistanceLimit;

    final diagnosticReference = correctMatch.variant.strokes;
    final sameStrokeCount = child.strokes.length == diagnosticReference.length;
    final signals = sameStrokeCount
        ? _strokeSignals(child.strokes, diagnosticReference)
        : null;
    final directionCorrect = signals == null ||
        !signals.directionEvaluated ||
        signals.directionScore >= _minimumDirectionScore;
    final orderCorrect = signals == null
        ? false
        : signals.strokeOrderScore >= _minimumStrokeOrderScore;
    final formationFailsShape = policy.enforceShape && !shapeCorrect;
    final failureReason = mirrored
        ? structure != null
            ? 'reversed-$target-geometry'
            : 'clearly-closer-to-mirrored-reference'
        : formationFailsShape
            ? structure?.failure ??
                vStructure?.failureReason ??
                'shape-does-not-match-valid-$target-reference'
            : null;

    return FormationValidationResult(
      orientationEvaluated: policy.validateOrientation,
      orientationCorrect: orientationCorrect,
      strokeCountCorrect: sameStrokeCount,
      strokeOrderCorrect: orderCorrect,
      similarityScore: _distanceToSimilarity(correctMatch.distance),
      feedback: mirrored
          ? 'Good try! Check the direction of the letter.'
          : formationFailsShape
              ? 'Good try! Make the letter shape a little clearer.'
              : null,
      actualStrokeCount: child.strokes.length,
      expectedStrokeCount: expected.strokes.length,
      normalizedBounds: child.bounds,
      correctFormationSimilarity: _distanceToSimilarity(correctMatch.distance),
      mirroredFormationSimilarity:
          _distanceToSimilarity(mirroredMatch.distance),
      orientationScore: mirroredMatch.distance - correctMatch.distance,
      directionScore: signals?.directionScore ?? 0,
      startEndScore: signals?.startEndScore ?? 0,
      strokeOrderScore: signals?.strokeOrderScore ?? 0,
      shapeSimilarity: _distanceToSimilarity(correctMatch.distance),
      strokeDirectionCorrect: directionCorrect,
      shapeCorrect: shapeCorrect,
      orientationPolicy: policy.orientationPolicy.name,
      orientationState: orientationState,
      matchedValidVariant: correctMatch.variant.name,
      failureReason: failureReason,
      enforceStrokeDirection: policy.enforceStrokeDirection,
      enforceStrokeOrder: policy.enforceStrokeOrder,
      enforceStrokeCount: policy.enforceStrokeCount,
      enforceShape: policy.enforceShape,
      detectedMainDiagonals: vStructure?.mainDiagonals,
      detectedBottomVertex: vStructure?.bottomVertex,
      detectedTopHorizontalStroke: vStructure?.topHorizontalStroke,
      structure: structure,
    );
  }

  FormationValidationResult _validateLowercase({
    required String target,
    required _NormalizedStrokes child,
    required _NormalizedStrokes expected,
    required FormationValidationPolicy policy,
  }) {
    final variants = _lowercaseReferenceVariants(target, expected.strokes);
    final correctMatch = _bestReferenceMatch(
      child.strokes,
      variants,
      useStrokeCorrespondence: policy.useStrokeCorrespondenceForOrientation,
      preferMatchingStrokeCount: true,
    );
    final mirroredVariants = variants
        .map(
          (variant) => _ReferenceVariant(
            variant.name,
            _mirrorStrokes(variant.strokes),
          ),
        )
        .toList(growable: false);
    final mirroredMatch = _bestReferenceMatch(
      child.strokes,
      mirroredVariants,
      useStrokeCorrespondence: policy.useStrokeCorrespondenceForOrientation,
      preferMatchingStrokeCount: true,
    );

    final referenceClearlyMirrored = policy.validateOrientation &&
        mirroredMatch.distance + lowercaseMirrorDistanceMargin <
            correctMatch.distance;
    final referenceClearlyCorrect = policy.validateOrientation &&
        correctMatch.distance + lowercaseMirrorDistanceMargin <
            mirroredMatch.distance;
    final qStructure = target == 'q'
        ? _evaluateLowercaseQStructure(child.strokes, child.bounds)
        : null;
    final structure = LetterStructure.evaluate(target, child.strokes);
    final clearlyMirrored = structure != null
        ? structure.mirrored ||
            (structure.ambiguous && referenceClearlyMirrored)
        : qStructure == null
            ? referenceClearlyMirrored
            : qStructure.orientation == _SpatialOrientation.mirrored
                ? true
                : qStructure.orientation == _SpatialOrientation.correct
                    ? false
                    : referenceClearlyMirrored;
    final clearlyCorrect = structure != null
        ? !structure.ambiguous && !structure.mirrored
        : qStructure == null
            ? referenceClearlyCorrect
            : qStructure.orientation == _SpatialOrientation.correct
                ? true
                : qStructure.orientation == _SpatialOrientation.mirrored
                    ? false
                    : referenceClearlyCorrect;
    final orientationState = !policy.validateOrientation
        ? 'AMBIGUOUS'
        : clearlyMirrored
            ? 'MIRRORED'
            : clearlyCorrect
                ? 'CORRECT'
                : 'AMBIGUOUS';

    final diagnosticReference = correctMatch.variant.strokes;
    final sameStrokeCount = child.strokes.length == diagnosticReference.length;
    final signals = sameStrokeCount
        ? _strokeSignals(child.strokes, diagnosticReference)
        : null;
    final directionCorrect = signals == null ||
        !signals.directionEvaluated ||
        signals.directionScore >= _minimumDirectionScore;
    final orderCorrect = signals == null
        ? false
        : signals.strokeOrderScore >= _minimumStrokeOrderScore;
    final shapeCorrect = structure != null
        ? structure.failure == null
        : qStructure?.shapeCorrect ??
            correctMatch.distance <= _uppercaseShapeDistanceLimit;
    final formationFailsShape = policy.enforceShape && !shapeCorrect;

    return FormationValidationResult(
      orientationEvaluated: policy.validateOrientation,
      orientationCorrect: !clearlyMirrored,
      strokeCountCorrect: sameStrokeCount,
      strokeOrderCorrect: orderCorrect,
      similarityScore: _distanceToSimilarity(correctMatch.distance),
      feedback: clearlyMirrored
          ? 'Good try! Check the direction of the letter.'
          : formationFailsShape
              ? 'Good try! Make the letter shape a little clearer.'
              : null,
      actualStrokeCount: child.strokes.length,
      expectedStrokeCount: expected.strokes.length,
      normalizedBounds: child.bounds,
      correctFormationSimilarity: _distanceToSimilarity(correctMatch.distance),
      mirroredFormationSimilarity:
          _distanceToSimilarity(mirroredMatch.distance),
      orientationScore: mirroredMatch.distance - correctMatch.distance,
      directionScore: signals?.directionScore ?? 0,
      startEndScore: signals?.startEndScore ?? 0,
      strokeOrderScore: signals?.strokeOrderScore ?? 0,
      shapeSimilarity: _distanceToSimilarity(correctMatch.distance),
      strokeDirectionCorrect: directionCorrect,
      shapeCorrect: shapeCorrect,
      orientationPolicy: policy.orientationPolicy.name,
      orientationState: orientationState,
      matchedValidVariant: correctMatch.variant.name,
      structure: structure,
      failureReason: clearlyMirrored
          ? structure != null
              ? 'n-stem-on-right'
              : qStructure == null
                  ? 'clearly-closer-to-mirrored-reference'
                  : 'q-descender-on-wrong-side'
          : formationFailsShape
              ? structure?.failure ?? 'q-missing-loop-or-descender-structure'
              : null,
      enforceStrokeDirection: policy.enforceStrokeDirection,
      enforceStrokeOrder: policy.enforceStrokeOrder,
      enforceStrokeCount: policy.enforceStrokeCount,
      enforceShape: policy.enforceShape,
    );
  }

  List<_ReferenceVariant> _lowercaseReferenceVariants(
    String target,
    List<List<Offset>> expected,
  ) {
    if (target == 'q' && expected.length == 2) {
      final loop = expected[0];
      final tail = expected[1];
      final reversedLoop = loop.reversed.toList(growable: false);
      final loopFirst = _joinStrokes([loop, tail]);
      final tailFirst = _joinStrokes([tail, loop]);
      return [
        _ReferenceVariant('q_loop_first', [loop, tail]),
        _ReferenceVariant('q_loop_first_reverse_loop', [reversedLoop, tail]),
        _ReferenceVariant('q_tail_first', [tail, loop]),
        _ReferenceVariant('q_tail_first_reverse_loop', [tail, reversedLoop]),
        _ReferenceVariant('q_continuous_loop_first', [loopFirst]),
        _ReferenceVariant('q_continuous_tail_first', [tailFirst]),
        _ReferenceVariant(
          'q_continuous_reverse_traversal',
          [loopFirst.reversed.toList(growable: false)],
        ),
      ];
    }

    final variants = <_ReferenceVariant>[
      _ReferenceVariant('${target}_demonstration', expected),
      _ReferenceVariant(
        '${target}_reverse_traversal',
        expected
            .map((stroke) => stroke.reversed.toList(growable: false))
            .toList(growable: false),
      ),
    ];

    if (expected.length > 1) {
      final alternativeOrder = expected.reversed.toList(growable: false);
      variants.add(
        _ReferenceVariant('${target}_alternative_order', alternativeOrder),
      );
      variants.add(
        _ReferenceVariant('${target}_continuous', [_joinStrokes(expected)]),
      );
      variants.add(
        _ReferenceVariant(
          '${target}_continuous_alternative_order',
          [_joinStrokes(alternativeOrder)],
        ),
      );
      variants.add(
        _ReferenceVariant(
          '${target}_continuous_reverse_traversal',
          [_joinStrokes(expected).reversed.toList(growable: false)],
        ),
      );
    }
    return variants;
  }

  List<Offset> _joinStrokes(List<List<Offset>> strokes) =>
      strokes.expand((stroke) => stroke).toList(growable: false);

  _QStructureEvaluation _evaluateLowercaseQStructure(
    List<List<Offset>> strokes,
    Rect bounds,
  ) {
    if (strokes.isEmpty || bounds.isEmpty) {
      return const _QStructureEvaluation(
        orientation: _SpatialOrientation.ambiguous,
        shapeCorrect: false,
      );
    }

    Rect? bodyBounds;
    double? tailX;
    var descenderPresent = false;

    if (strokes.length > 1) {
      final strokeBounds =
          strokes.map(_boundsForPoints).toList(growable: false);
      var tailIndex = -1;
      var bestTailScore = double.negativeInfinity;
      for (var index = 0; index < strokeBounds.length; index++) {
        final candidate = strokeBounds[index];
        if (candidate.height < bounds.height * 0.38) continue;
        final narrowness = 1 -
            (candidate.width / math.max(candidate.height, 0.0001))
                .clamp(0.0, 1.0);
        final score = candidate.height * 0.70 + narrowness * 0.30;
        if (score > bestTailScore) {
          bestTailScore = score;
          tailIndex = index;
        }
      }
      if (tailIndex >= 0) {
        final tailBounds = strokeBounds[tailIndex];
        tailX = tailBounds.center.dx;
        descenderPresent = tailBounds.height >= bounds.height * 0.38;
        final bodyCandidates = <Rect>[
          for (var index = 0; index < strokeBounds.length; index++)
            if (index != tailIndex) strokeBounds[index],
        ];
        if (bodyCandidates.isNotEmpty) {
          bodyBounds = bodyCandidates.reduce(
            (best, candidate) =>
                candidate.width * candidate.height > best.width * best.height
                    ? candidate
                    : best,
          );
          descenderPresent = descenderPresent &&
              tailBounds.bottom >= bodyBounds.bottom + bounds.height * 0.08;
        }
      }
    } else {
      final stroke = strokes.single;
      final maximumY = stroke.map((point) => point.dy).reduce(math.max);
      final minimumY = stroke.map((point) => point.dy).reduce(math.min);
      final height = maximumY - minimumY;
      final tailBand = stroke
          .where((point) => point.dy >= maximumY - height * 0.10)
          .toList(growable: false);
      final bodyPoints = stroke
          .where((point) => point.dy <= maximumY - height * 0.20)
          .toList(growable: false);
      if (tailBand.isNotEmpty && bodyPoints.length >= 4) {
        tailX = tailBand.map((point) => point.dx).reduce((a, b) => a + b) /
            tailBand.length;
        bodyBounds = _boundsForPoints(bodyPoints);
        descenderPresent =
            height >= 0.55 && maximumY >= bodyBounds.bottom + height * 0.12;
      }
    }

    if (tailX == null || bodyBounds == null) {
      return const _QStructureEvaluation(
        orientation: _SpatialOrientation.ambiguous,
        shapeCorrect: false,
      );
    }

    final bodyIsLoopSized = bodyBounds.width >= bounds.width * 0.38 &&
        bodyBounds.height >= bounds.height * 0.24;
    final sideMargin = math.max(0.045, bounds.width * 0.08);
    final orientation = tailX >= bodyBounds.center.dx + sideMargin
        ? _SpatialOrientation.correct
        : tailX <= bodyBounds.center.dx - sideMargin
            ? _SpatialOrientation.mirrored
            : _SpatialOrientation.ambiguous;
    return _QStructureEvaluation(
      orientation: orientation,
      shapeCorrect: bodyIsLoopSized && descenderPresent,
    );
  }

  _VStructureEvaluation _evaluateUppercaseVStructure(
    List<List<Offset>> strokes,
    Rect bounds,
  ) {
    if (strokes.isEmpty || bounds.isEmpty) {
      return const _VStructureEvaluation(
        mainDiagonals: false,
        bottomVertex: false,
        topHorizontalStroke: false,
      );
    }

    final topLimit = bounds.top + bounds.height * 0.30;
    var positiveDiagonalLength = 0.0;
    var negativeDiagonalLength = 0.0;
    var longestTopHorizontalRun = 0.0;

    for (final stroke in strokes) {
      var currentHorizontalRun = 0.0;
      for (var index = 1; index < stroke.length; index++) {
        final start = stroke[index - 1];
        final end = stroke[index];
        final delta = end - start;
        final length = delta.distance;
        if (length == 0) continue;

        final midpointY = (start.dy + end.dy) / 2;
        final isTopHorizontal =
            midpointY <= topLimit && delta.dx.abs() >= delta.dy.abs() * 2.5;
        if (isTopHorizontal) {
          currentHorizontalRun += length;
          longestTopHorizontalRun =
              math.max(longestTopHorizontalRun, currentHorizontalRun);
        } else {
          currentHorizontalRun = 0;
        }

        final isDiagonal = delta.dx.abs() >= delta.dy.abs() * 0.28 &&
            delta.dy.abs() >= delta.dx.abs() * 0.45;
        if (isDiagonal) {
          if (delta.dx * delta.dy > 0) {
            positiveDiagonalLength += length;
          } else {
            negativeDiagonalLength += length;
          }
        }
      }
    }

    final points = strokes.expand((stroke) => stroke).toList(growable: false);
    final bottomPoint = points.reduce(
      (lowest, point) => point.dy > lowest.dy ? point : lowest,
    );
    final upperPoints = points
        .where((point) => point.dy <= bounds.top + bounds.height * 0.36)
        .toList(growable: false);
    final horizontalVertexMargin = bounds.width * 0.14;
    final hasUpperLeft = upperPoints.any(
      (point) => point.dx <= bottomPoint.dx - horizontalVertexMargin,
    );
    final hasUpperRight = upperPoints.any(
      (point) => point.dx >= bottomPoint.dx + horizontalVertexMargin,
    );
    final bottomVertex = bottomPoint.dy >= bounds.top + bounds.height * 0.78 &&
        hasUpperLeft &&
        hasUpperRight;
    final diagonalThreshold = math.max(0.30, bounds.height * 0.42);
    final mainDiagonals = positiveDiagonalLength >= diagonalThreshold &&
        negativeDiagonalLength >= diagonalThreshold;
    final meaningfulHorizontalThreshold = math.max(0.22, bounds.width * 0.36);
    final topHorizontalStroke =
        longestTopHorizontalRun >= meaningfulHorizontalThreshold;

    return _VStructureEvaluation(
      mainDiagonals: mainDiagonals,
      bottomVertex: bottomVertex,
      topHorizontalStroke: topHorizontalStroke,
    );
  }

  Rect _boundsForPoints(List<Offset> points) {
    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    for (final point in points) {
      left = math.min(left, point.dx);
      top = math.min(top, point.dy);
      right = math.max(right, point.dx);
      bottom = math.max(bottom, point.dy);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  List<_ReferenceVariant> _uppercaseReferenceVariants(
    String target,
    List<List<Offset>> expected,
  ) {
    if (target == 'D' && expected.length == 2) {
      final stem = expected[0];
      final curve = expected[1];
      final insetCurve = <Offset>[];
      for (var index = 0; index < curve.length; index++) {
        final progress = index / (curve.length - 1);
        final endpointWeight = math.pow((progress * 2 - 1).abs(), 4).toDouble();
        insetCurve.add(
          Offset(curve[index].dx - 0.14 * endpointWeight, curve[index].dy),
        );
      }
      return [
        _ReferenceVariant('D_STEM_FIRST', [stem, curve]),
        _ReferenceVariant('D_CURVE_FIRST', [curve, stem]),
        _ReferenceVariant('D_INSET_STEM_FIRST', [stem, insetCurve]),
        _ReferenceVariant('D_INSET_CURVE_FIRST', [insetCurve, stem]),
      ];
    }

    if (target == 'Z' && expected.length == 1) {
      final stroke = expected.single;
      final topLeft = stroke.first;
      final bottomRight = stroke.last;
      final topRight = stroke.reduce(
        (best, point) => point.dx - point.dy > best.dx - best.dy ? point : best,
      );
      final bottomLeft = stroke.reduce(
        (best, point) => point.dy - point.dx > best.dy - best.dx ? point : best,
      );
      final segmented = <List<Offset>>[
        _resample([topLeft, topRight], _samplesPerStroke),
        _resample([topRight, bottomLeft], _samplesPerStroke),
        _resample([bottomLeft, bottomRight], _samplesPerStroke),
      ];
      return [
        _ReferenceVariant('Z_CONTINUOUS', expected),
        _ReferenceVariant('Z_THREE_STROKE', segmented),
        _ReferenceVariant(
          'Z_REVERSE_TRAVERSAL',
          expected
              .map((stroke) => stroke.reversed.toList(growable: false))
              .toList(growable: false),
        ),
      ];
    }

    final variants = <_ReferenceVariant>[
      _ReferenceVariant('${target}_DEMONSTRATION', expected),
      _ReferenceVariant(
        '${target}_REVERSE_TRAVERSAL',
        expected
            .map((stroke) => stroke.reversed.toList(growable: false))
            .toList(growable: false),
      ),
    ];
    if (expected.length > 1) {
      variants.add(
        _ReferenceVariant(
          '${target}_ALTERNATIVE_ORDER',
          expected.reversed.toList(growable: false),
        ),
      );
    }
    return variants;
  }

  _ReferenceMatch _bestReferenceMatch(
    List<List<Offset>> child,
    List<_ReferenceVariant> variants, {
    required bool useStrokeCorrespondence,
    bool preferMatchingStrokeCount = false,
  }) {
    late _ReferenceVariant bestVariant;
    var bestDistance = double.infinity;
    var bestTieBreaker = double.infinity;
    final hasMatchingStrokeCount = variants.any(
      (variant) => variant.strokes.length == child.length,
    );
    for (final variant in variants) {
      if (preferMatchingStrokeCount &&
          useStrokeCorrespondence &&
          hasMatchingStrokeCount &&
          variant.strokes.length != child.length) {
        continue;
      }
      final structuralDistance = _structuralDistance(child, variant.strokes);
      final correspondenceDistance = child.length == variant.strokes.length
          ? _reversibleOrderedDistance(child, variant.strokes)
          : double.infinity;
      final distance =
          useStrokeCorrespondence && correspondenceDistance.isFinite
              ? structuralDistance * 0.55 + correspondenceDistance * 0.45
              : structuralDistance;
      final tieBreaker = child.length == variant.strokes.length
          ? _orderedDistance(child, variant.strokes)
          : double.infinity;
      if (distance < bestDistance - 0.000001 ||
          ((distance - bestDistance).abs() <= 0.000001 &&
              tieBreaker < bestTieBreaker)) {
        bestVariant = variant;
        bestDistance = distance;
        bestTieBreaker = tieBreaker;
      }
    }
    return _ReferenceMatch(bestVariant, bestDistance);
  }

  double _reversibleOrderedDistance(
    List<List<Offset>> source,
    List<List<Offset>> destination,
  ) {
    if (source.length != destination.length || source.isEmpty) {
      return double.infinity;
    }
    var total = 0.0;
    for (var index = 0; index < source.length; index++) {
      final direct =
          _pointwiseStrokeDistance(source[index], destination[index]);
      final reverse = _pointwiseStrokeDistance(
        source[index].reversed.toList(growable: false),
        destination[index],
      );
      total += math.min(direct, reverse);
    }
    return total / source.length;
  }

  double _pointwiseStrokeDistance(List<Offset> left, List<Offset> right) {
    if (left.isEmpty || right.isEmpty) return double.infinity;
    final samples = math.min(left.length, right.length);
    var total = 0.0;
    for (var sample = 0; sample < samples; sample++) {
      final leftIndex = samples == 1
          ? 0
          : (sample * (left.length - 1) / (samples - 1)).round();
      final rightIndex = samples == 1
          ? 0
          : (sample * (right.length - 1) / (samples - 1)).round();
      total += (left[leftIndex] - right[rightIndex]).distance;
    }
    return total / samples;
  }

  FormationValidationResult _validateSinhala(
    _NormalizedStrokes child,
    CharacterStrokeDefinition definition,
  ) {
    // Adapt only the reference to the child's ink aspect ratio. Teaching
    // paths can have unequal margins on a square canvas.
    final base =
        _normalize(_sampleDefinition(definition, const Size.square(400)));
    final aspect = child.bounds.width / math.max(.01, child.bounds.height);
    final stretch =
        (aspect * base.bounds.height / base.bounds.width).clamp(.5, 2.0);
    final reference =
        _normalize(_sampleDefinition(definition, Size(400 * stretch, 400)))
            .strokes;
    final ink = child.strokes;
    final mirror = _mirrorStrokes(reference);
    final distance = _structuralDistance(ink, reference);
    final reversed = _structuralDistance(ink, mirror);
    final separation = _structuralDistance(reference, mirror);
    // Closely spaced loops can look similar in both orientations. Require
    // evidence relative to this character's own reference asymmetry.
    final margin = math.max(.025, separation * .32);
    final distinguishable = separation > .045;
    final mirrored =
        distinguishable && reversed < .13 && reversed + margin < distance;
    final ambiguous = !distinguishable || (distance - reversed).abs() <= margin;

    double length(List<Offset> path) {
      var sum = 0.0;
      for (var i = 1; i < path.length; i++) {
        sum += (path[i] - path[i - 1]).distance;
      }
      return sum;
    }

    double total(List<List<Offset>> paths) =>
        paths.fold<double>(0, (sum, path) => sum + length(path));
    final ratio = total(ink) / total(reference);
    // Check long unsupported sections in both directions (missing feature
    // or extra stroke), allowing local gaps and short retracing.
    bool unsupported(List<List<Offset>> paths, List<List<Offset>> other) {
      final points = other.expand((s) => s).toList();
      for (final path in paths) {
        var run = 0.0;
        for (var i = 1; i < path.length; i++) {
          final point = path[i];
          if (points.any((p) => (point - p).distanceSquared < .16 * .16)) {
            run = 0;
          } else {
            run += (point - path[i - 1]).distance;
            if (run > .65) return true;
          }
        }
      }
      return false;
    }

    final nearest = mirrored ? mirror : reference;
    // A large closed outline enclosing the writing is unrelated ink.
    final enclosure = ink.length > 1 &&
        ink.any((path) =>
            (path.first - path.last).distance < .08 &&
            length(path) > 3 &&
            path.where((p) => !child.bounds.deflate(.04).contains(p)).length >
                .85 * path.length);
    // A short path is suspicious only when its geometry also diverges.
    final deviation = math.min(distance, reversed);
    String? structuralFailure() {
      if (enclosure) return 'extra-outline';
      if (ratio < .6 ||
          (ratio < .8 && deviation > .06) ||
          (ratio < .9 && deviation > .085)) {
        return 'incomplete';
      }
      if (ratio > 1.65) return 'excess-ink';
      if (deviation > .15 || (stretch >= 2 && deviation > .095)) {
        return 'shape-mismatch';
      }
      if (unsupported(ink, nearest)) return 'unmatched-ink';
      if (unsupported(nearest, ink)) {
        // බ may connect its bottom-left loop directly to the inner hook,
        // leaving more white space above the loop than the teaching path.
        if (definition.character != 'බ' || !_hasLowerLeftLoop(ink)) {
          return 'missing-component';
        }
      }
      return null;
    }

    final reason = structuralFailure();
    final countMatches = ink.length == reference.length;
    final signals = countMatches ? _strokeSignals(ink, reference) : null;
    final similarity = _distanceToSimilarity(distance);
    return FormationValidationResult(
      orientationPolicy: 'sinhala-reference',
      orientationEvaluated: distinguishable,
      orientationCorrect: !mirrored,
      orientationState: mirrored
          ? 'MIRRORED'
          : ambiguous
              ? 'AMBIGUOUS'
              : 'CORRECT',
      actualStrokeCount: ink.length,
      expectedStrokeCount: reference.length,
      strokeCountCorrect: countMatches,
      strokeOrderCorrect: signals == null || ink.length < 2
          ? null
          : signals.strokeOrderScore >= .8,
      directionScore: signals?.directionScore ?? 0,
      strokeDirectionCorrect: signals != null && signals.directionEvaluated
          ? signals.directionScore >= .5
          : null,
      strokeOrderScore: signals?.strokeOrderScore ?? 0,
      normalizedBounds: child.bounds,
      similarityScore: similarity,
      shapeSimilarity: similarity,
      correctFormationSimilarity: similarity,
      mirroredFormationSimilarity: _distanceToSimilarity(reversed),
      enforceShape: true,
      shapeCorrect: reason == null,
      failureReason: mirrored ? 'mirrored' : reason,
      feedback:
          mirrored || reason != null ? 'Needs Practice — Try Again' : null,
    );
  }

  bool _hasLowerLeftLoop(List<List<Offset>> strokes) {
    for (final path in strokes) {
      for (var i = 0; i < path.length; i++) {
        if (path[i].dx > .45 || path[i].dy < .65) continue;
        var bounds = Rect.fromPoints(path[i], path[i]);
        for (var j = i + 1; j < path.length; j++) {
          bounds = bounds.expandToInclude(Rect.fromPoints(path[j], path[j]));
          if (bounds.right > .5 || bounds.top < .6) break;
          if (bounds.width > .1 &&
              bounds.height > .1 &&
              (path[j] - path[i]).distance < .085) {
            return true;
          }
        }
      }
    }
    return false;
  }

  List<List<Offset>> _mirrorStrokes(List<List<Offset>> strokes) => strokes
      .map(
        (stroke) => stroke
            .map((point) => Offset(1 - point.dx, point.dy))
            .toList(growable: false),
      )
      .toList(growable: false);

  _StrokeSignals _strokeSignals(
    List<List<Offset>> actual,
    List<List<Offset>> expected,
  ) {
    var endpointTotal = 0.0;
    var endpointCount = 0;
    var minimumDirection = 1.0;
    var directionCount = 0;

    for (var index = 0; index < actual.length; index++) {
      final actualStroke = actual[index];
      final expectedStroke = expected[index];
      if (actualStroke.isEmpty || expectedStroke.isEmpty) continue;

      endpointTotal += _regionScore(actualStroke.first, expectedStroke.first);
      endpointTotal += _regionScore(actualStroke.last, expectedStroke.last);
      endpointCount += 2;

      final actualDirection = actualStroke.last - actualStroke.first;
      final expectedDirection = expectedStroke.last - expectedStroke.first;
      if (actualDirection.distance >= 0.08 &&
          expectedDirection.distance >= 0.08) {
        final cosine = (actualDirection.dx * expectedDirection.dx +
                actualDirection.dy * expectedDirection.dy) /
            (actualDirection.distance * expectedDirection.distance);
        minimumDirection = math.min(
          minimumDirection,
          (cosine.clamp(-1.0, 1.0) + 1) / 2,
        );
        directionCount++;
      }
    }

    final startEndScore =
        endpointCount == 0 ? 0.0 : endpointTotal / endpointCount;
    final directionScore = directionCount == 0 ? 1.0 : minimumDirection;
    final strokeOrderScore = _distanceToSimilarity(
      _orderedDistance(actual, expected),
    );
    return _StrokeSignals(
      startEndScore: startEndScore,
      directionScore: directionScore,
      strokeOrderScore: strokeOrderScore,
      directionEvaluated: directionCount > 0,
    );
  }

  double _regionScore(Offset actual, Offset expected) =>
      (1 - (actual - expected).distance / _startEndTolerance).clamp(0.0, 1.0);

  List<List<Offset>> _sampleDefinition(
    CharacterStrokeDefinition definition,
    Size sourceSize,
  ) {
    final referenceSize =
        sourceSize.isEmpty ? const Size(1000, 1000) : sourceSize;
    return definition.strokes.map((stroke) {
      final path = stroke.buildPath(referenceSize);
      final points = <Offset>[];
      for (final metric in path.computeMetrics()) {
        for (var index = 0; index < _samplesPerStroke; index++) {
          final distance = metric.length * index / (_samplesPerStroke - 1);
          final tangent = metric.getTangentForOffset(distance);
          if (tangent != null) points.add(tangent.position);
        }
      }
      return points;
    }).toList(growable: false);
  }

  _NormalizedStrokes _normalize(List<List<Offset>> source) {
    final usable = source
        .map(
          (stroke) => stroke
              .where((point) => point.dx.isFinite && point.dy.isFinite)
              .toList(growable: false),
        )
        .where((stroke) => stroke.isNotEmpty)
        .toList(growable: false);
    if (usable.isEmpty) return const _NormalizedStrokes([], Rect.zero);

    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    for (final point in usable.expand((stroke) => stroke)) {
      left = math.min(left, point.dx);
      top = math.min(top, point.dy);
      right = math.max(right, point.dx);
      bottom = math.max(bottom, point.dy);
    }
    final width = right - left;
    final height = bottom - top;
    final extent = math.max(width, height);
    if (extent <= 0) return const _NormalizedStrokes([], Rect.zero);
    final horizontalInset = (1 - width / extent) / 2;
    final verticalInset = (1 - height / extent) / 2;

    // Positive scale and translation only: orientation, sequence, and travel
    // direction remain exactly as the child produced them.
    final normalized = usable.map((stroke) {
      final points = stroke
          .map(
            (point) => Offset(
              horizontalInset + (point.dx - left) / extent,
              verticalInset + (point.dy - top) / extent,
            ),
          )
          .toList(growable: false);
      return _resample(points, _samplesPerStroke);
    }).toList(growable: false);
    return _NormalizedStrokes(
      normalized,
      Rect.fromLTRB(
        horizontalInset,
        verticalInset,
        horizontalInset + width / extent,
        verticalInset + height / extent,
      ),
    );
  }

  List<Offset> _resample(List<Offset> points, int sampleCount) {
    if (points.length < 2) return points;
    final cumulative = <double>[0];
    for (var index = 1; index < points.length; index++) {
      cumulative
          .add(cumulative.last + (points[index] - points[index - 1]).distance);
    }
    final total = cumulative.last;
    if (total <= 0) return [points.first];
    final result = <Offset>[];
    var segment = 1;
    for (var sample = 0; sample < sampleCount; sample++) {
      final target = total * sample / (sampleCount - 1);
      while (segment < cumulative.length - 1 && cumulative[segment] < target) {
        segment++;
      }
      final startDistance = cumulative[segment - 1];
      final segmentLength = cumulative[segment] - startDistance;
      final fraction =
          segmentLength == 0 ? 0.0 : (target - startDistance) / segmentLength;
      result.add(Offset.lerp(points[segment - 1], points[segment], fraction)!);
    }
    return result;
  }

  double _symmetricChamfer(List<Offset> left, List<Offset> right) {
    if (left.isEmpty || right.isEmpty) return double.infinity;
    double directed(List<Offset> source, List<Offset> destination) {
      var total = 0.0;
      for (final point in source) {
        var nearestSquared = double.infinity;
        for (final candidate in destination) {
          final dx = point.dx - candidate.dx;
          final dy = point.dy - candidate.dy;
          nearestSquared = math.min(nearestSquared, dx * dx + dy * dy);
        }
        total += math.sqrt(nearestSquared);
      }
      return total / source.length;
    }

    return (directed(left, right) + directed(right, left)) / 2;
  }

  /// A stroke-count-independent shape distance that also compares local line
  /// orientation. This prevents a straight stem on the wrong side from being
  /// cheaply matched to a nearby curved edge with a different tangent.
  double _structuralDistance(
    List<List<Offset>> source,
    List<List<Offset>> destination,
  ) {
    final sourcePoints = source.expand((stroke) => stroke).toList();
    final destinationPoints = destination.expand((stroke) => stroke).toList();
    final positional = _symmetricChamfer(sourcePoints, destinationPoints);
    final oriented = _symmetricOrientedDistance(source, destination);
    return positional * 0.35 + oriented * 0.65;
  }

  double _symmetricOrientedDistance(
    List<List<Offset>> left,
    List<List<Offset>> right,
  ) {
    final leftPoints = _orientedPoints(left);
    final rightPoints = _orientedPoints(right);
    if (leftPoints.isEmpty || rightPoints.isEmpty) return double.infinity;

    double directed(
      List<_OrientedPoint> source,
      List<_OrientedPoint> destination,
    ) {
      var total = 0.0;
      for (final point in source) {
        var nearest = double.infinity;
        for (final candidate in destination) {
          final spatial = (point.position - candidate.position).distance;
          final alignment = (point.tangent.dx * candidate.tangent.dx +
                  point.tangent.dy * candidate.tangent.dy)
              .abs()
              .clamp(0.0, 1.0);
          final cost = spatial + _tangentWeight * (1 - alignment);
          nearest = math.min(nearest, cost);
        }
        total += nearest;
      }
      return total / source.length;
    }

    return (directed(leftPoints, rightPoints) +
            directed(rightPoints, leftPoints)) /
        2;
  }

  List<_OrientedPoint> _orientedPoints(List<List<Offset>> strokes) {
    final result = <_OrientedPoint>[];
    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      for (var index = 0; index < stroke.length; index++) {
        final before = stroke[index == 0 ? 0 : index - 1];
        final after = stroke[index == stroke.length - 1 ? index : index + 1];
        final delta = after - before;
        final length = delta.distance;
        if (length == 0) continue;
        result.add(
          _OrientedPoint(
            stroke[index],
            Offset(delta.dx / length, delta.dy / length),
          ),
        );
      }
    }
    return result;
  }

  double _orderedDistance(
    List<List<Offset>> source,
    List<List<Offset>> destination,
  ) {
    if (source.length != destination.length || source.isEmpty) {
      return double.infinity;
    }
    var total = 0.0;
    var compared = 0;
    for (var strokeIndex = 0; strokeIndex < source.length; strokeIndex++) {
      final sourceStroke = source[strokeIndex];
      final destinationStroke = destination[strokeIndex];
      if (sourceStroke.isEmpty || destinationStroke.isEmpty) continue;
      final samples = math.min(sourceStroke.length, destinationStroke.length);
      for (var sample = 0; sample < samples; sample++) {
        final sourceIndex = samples == 1
            ? 0
            : (sample * (sourceStroke.length - 1) / (samples - 1)).round();
        final destinationIndex = samples == 1
            ? 0
            : (sample * (destinationStroke.length - 1) / (samples - 1)).round();
        total +=
            (sourceStroke[sourceIndex] - destinationStroke[destinationIndex])
                .distance;
        compared++;
      }
    }
    return compared == 0 ? double.infinity : total / compared;
  }

  double _distanceToSimilarity(double distance) =>
      distance.isFinite ? (1 - distance / math.sqrt2).clamp(0.0, 1.0) : 0;
}

class _NormalizedStrokes {
  const _NormalizedStrokes(this.strokes, this.bounds);

  final List<List<Offset>> strokes;
  final Rect bounds;
}

class _OrientedPoint {
  const _OrientedPoint(this.position, this.tangent);

  final Offset position;
  final Offset tangent;
}

class _StrokeSignals {
  const _StrokeSignals({
    required this.startEndScore,
    required this.directionScore,
    required this.strokeOrderScore,
    required this.directionEvaluated,
  });

  final double startEndScore;
  final double directionScore;
  final double strokeOrderScore;
  final bool directionEvaluated;

  double get combinedScore =>
      startEndScore * 0.45 + directionScore * 0.25 + strokeOrderScore * 0.30;
}

class _ReferenceVariant {
  const _ReferenceVariant(this.name, this.strokes);

  final String name;
  final List<List<Offset>> strokes;
}

class _ReferenceMatch {
  const _ReferenceMatch(this.variant, this.distance);

  final _ReferenceVariant variant;
  final double distance;
}

enum _SpatialOrientation { correct, mirrored, ambiguous }

class _QStructureEvaluation {
  const _QStructureEvaluation({
    required this.orientation,
    required this.shapeCorrect,
  });

  final _SpatialOrientation orientation;
  final bool shapeCorrect;
}

class _VStructureEvaluation {
  const _VStructureEvaluation({
    required this.mainDiagonals,
    required this.bottomVertex,
    required this.topHorizontalStroke,
  });

  final bool mainDiagonals;
  final bool bottomVertex;
  final bool topHorizontalStroke;

  bool get shapeCorrect =>
      mainDiagonals && bottomVertex && !topHorizontalStroke;

  String get failureReason {
    if (topHorizontalStroke) return 'meaningful-top-horizontal-stroke';
    if (!mainDiagonals) return 'missing-two-main-diagonals';
    return 'missing-bottom-vertex';
  }
}
