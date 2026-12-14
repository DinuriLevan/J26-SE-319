import 'dart:math' as math;

import 'package:akurin/features/handwriting/data/sinhala_strokes.dart';
import 'package:akurin/features/handwriting/models/character_stroke_definition.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/services/handwriting_formation_validator.dart';
import 'package:akurin/features/handwriting/sinhala_handwriting_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sinhala_attempts.dart';
import 'sinhala_followup_attempts.dart';
import 'sinhala_evening_attempts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (index, entry) in [
    ...sinhalaAttempts.entries,
    ...followupAttempts.entries,
    ...eveningAttempts.entries
  ].indexed) {
    test('reconstructed $index ${entry.key}', () {
      final r = const HandwritingFormationValidator().validate(
          target: entry.key,
          language: HandwritingLanguage.sinhala,
          strokes: entry.value,
          sourceSize: const Size(300, 400));
      expect(r.formationCorrect, isTrue,
          reason: '${entry.key} ${r.failureReason} ${r.shapeSimilarity}');
    });
  }
  for (final letter in sinhalaLearningCharacters) {
    test('empty $letter cannot pass formation validation', () {
      final result = const HandwritingFormationValidator().validate(
        target: letter,
        language: HandwritingLanguage.sinhala,
        strokes: const [],
        sourceSize: const Size(300, 400),
      );
      expect(result.formationCorrect, isFalse);
      expect(result.finalCorrect(recognitionCorrect: true), isFalse);
    });
  }
  for (final (source, target) in [
    ('ඈ', 'ඇ'),
    ('ඌ', 'උ'),
    ('ඒ', 'එ'),
    ('ඕ', 'ඔ'),
    ('ණ', 'න'),
    ('ථ', 'ත'),
    ('ෂ', 'ශ'),
  ]) {
    test('classifier disagreement rejects $source geometry as $target', () {
      const size = Size(300, 400);
      final strokes = [
        for (final stroke in sinhalaStrokes[source]!.strokes)
          for (final metric in stroke.buildPath(size).computeMetrics())
            [
              for (var i = 0; i <= 150; i++)
                metric.getTangentForOffset(metric.length * i / 150)!.position
            ],
      ];
      final result = const HandwritingFormationValidator().validate(
        target: target,
        language: HandwritingLanguage.sinhala,
        strokes: strokes,
        sourceSize: size,
      );
      expect(result.finalCorrect(recognitionCorrect: false), isFalse,
          reason: '$source was accepted as $target without recognition; '
              'shape=${result.shapeSimilarity}, '
              'mirrored=${result.mirroredFormationSimilarity}, '
              'reason=${result.failureReason}');
    });
  }
  test(
      'bundled Sinhala UTF-8 labels retain export order independently of selection',
      () async {
    final text =
        await rootBundle.loadString(HandwritingModelType.sinhala.labelsAsset);
    final labels = text.trim().split(RegExp(r'\r?\n'));
    expect(labels.join(), 'අආඇඈඉඊඋඌඑඒඔඕකගචජටඩණතථදධනපබමයරලවශෂසහළ');
    expect(labels, hasLength(36));
    expect(sinhalaLearningCharacters, unorderedEquals(labels));
  });
  for (final letter in sinhalaLearningCharacters) {
    test('Sinhala $letter geometry, traversal and recognition gates', () {
      const size = Size(300, 400);
      final paths = [
        for (final stroke in sinhalaStrokes[letter]!.strokes)
          for (final m in stroke.buildPath(size).computeMetrics())
            [
              for (var i = 0; i <= 150; i++)
                m.getTangentForOffset(m.length * i / 150)!.position
            ],
      ];
      FormationValidationResult check(List<List<Offset>> strokes) =>
          const HandwritingFormationValidator().validate(
              target: letter,
              language: HandwritingLanguage.sinhala,
              strokes: strokes,
              sourceSize: size);
      final normal = check(paths);
      expect(normal.formationCorrect, isTrue, reason: normal.failureReason);
      expect(normal.finalCorrect(recognitionCorrect: false), isFalse);
      for (final scale in [.4, 1.2]) {
        final split = <List<Offset>>[];
        for (final path in paths.reversed) {
          final points = [
            for (final p in path.reversed)
              Offset(p.dx * scale + 26,
                  p.dy * scale + 12 + scale * math.sin(p.dx / 12) * 2)
          ];
          split.addAll([points.sublist(0, 75), points.sublist(76)]);
        }
        final variant = check(split);
        expect(variant.formationCorrect, isTrue, reason: variant.failureReason);
      }
      final mirrored = check([
        for (final path in paths)
          [for (final p in path) Offset(size.width - p.dx, p.dy)]
      ]);
      if (normal.orientationEvaluated) {
        expect(mirrored.orientationState, 'MIRRORED');
        expect(mirrored.finalCorrect(recognitionCorrect: true), isFalse);
      }
      expect(check([paths.first.take(32).toList()]).formationCorrect, isFalse);
      expect(
          check([
            ...paths,
            const [
              Offset.zero,
              Offset(300, 0),
              Offset(300, 400),
              Offset(0, 400),
              Offset.zero
            ]
          ]).formationCorrect,
          isFalse);
      expect(
          check([
            [for (var i = 0; i < 30; i++) Offset(i * 9, i.isEven ? 20 : 300)]
          ]).formationCorrect,
          isFalse);
    });
  }
}
