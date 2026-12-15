import 'dart:ui';

import 'package:akurin/features/handwriting/models/character_stroke_definition.dart';
import 'package:akurin/features/handwriting/services/handwriting_stroke_validator.dart';
import 'package:akurin/features/handwriting/sinhala_handwriting_screen.dart';
import 'package:flutter_test/flutter_test.dart';

List<List<Offset>> fixture(StrokeRule rule, Size size, int samples) =>
    rule.definition.strokes.map((stroke) {
      final metrics =
          stroke.buildPath(const Size.square(300)).computeMetrics().toList();
      if (metrics.isEmpty) return [stroke.start * size.shortestSide];
      final metric = metrics.first;
      return [
        for (var i = 0; i <= samples; i++)
          metric.getTangentForOffset(metric.length * i / samples)!.position *
                  (size.shortestSide / 300) +
              const Offset(15, 25),
      ];
    }).toList();

void main() {
  const validator = HandwritingStrokeValidator();
  for (final (language, letters) in [
    (
      HandwritingLanguage.english,
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'.split('')
    ),
    (HandwritingLanguage.sinhala, sinhalaLearningCharacters),
  ]) {
    for (final target in letters) {
      test('$target has a demonstration rule and matches the taught order', () {
        final rule = StrokeRule.find(target, language)!;
        for (final (size, density) in [
          (const Size(250, 350), 15),
          (const Size(470, 530), 64)
        ]) {
          final strokes = fixture(rule, size, density);
          final taught = validator.validate(
              target: target, language: language, strokes: strokes);
          expect(taught.isValid, isTrue, reason: taught.diagnostics);
          expect(taught.physicalCount, rule.definition.strokes.length);
          expect(taught.logicalCount, rule.definition.strokes.length,
              reason: taught.diagnostics);
          final reversedDirection = validator.validate(
              target: target,
              language: language,
              strokes:
                  strokes.map((stroke) => stroke.reversed.toList()).toList());
          expect(reversedDirection.countStatus, taught.countStatus);
          expect(reversedDirection.orderStatus, taught.orderStatus);
          if (rule.orderEnforced) {
            expect(taught.orderStatus, StrokeCheckStatus.passed);
            final reordered = validator.validate(
                target: target,
                language: language,
                strokes: [strokes.last, ...strokes.take(strokes.length - 1)]);
            expect(reordered.issue, StrokeIssue.order,
                reason: reordered.diagnostics);
            expect(reordered.countStatus, StrokeCheckStatus.passed);
          } else if (strokes.length == 1) {
            expect(taught.orderStatus, StrokeCheckStatus.notApplicable);
          } else {
            expect(taught.orderStatus, StrokeCheckStatus.unverified);
          }
        }
      });
    }
  }

  test('A accepts joined diagonals and an interrupted diagonal', () {
    const language = HandwritingLanguage.english;
    final a =
        fixture(StrokeRule.find('A', language)!, const Size.square(300), 40);
    final joined =
        validator.validate(target: 'A', language: language, strokes: [
      [...a[0].reversed, ...a[1].skip(1)],
      a[2]
    ]);
    expect(joined.countStatus, StrokeCheckStatus.passed,
        reason: joined.diagnostics);
    expect(joined.orderStatus, StrokeCheckStatus.passed);
    expect(joined.physicalCount, 2);
    expect(joined.logicalCount, 3);
    final interrupted = validator.validate(
        target: 'A',
        language: language,
        strokes: [a[0].take(20).toList(), a[0].skip(21).toList(), a[1], a[2]]);
    expect(interrupted.countStatus, StrokeCheckStatus.passed,
        reason: interrupted.diagnostics);
    expect(interrupted.orderStatus, StrokeCheckStatus.passed);
    expect(interrupted.physicalCount, 4);
    expect(interrupted.logicalCount, 3);
  });

  test('i identifies a tap as a dot and detects a confirmed missing dot', () {
    const language = HandwritingLanguage.english;
    final i =
        fixture(StrokeRule.find('i', language)!, const Size.square(300), 32);
    final dotted =
        validator.validate(target: 'i', language: language, strokes: [
      i[0],
      [i[1].first]
    ]);
    expect(dotted.orderStatus, StrokeCheckStatus.passed);
    final missing =
        validator.validate(target: 'i', language: language, strokes: [i[0]]);
    expect(missing.issue, StrokeIssue.missing);
  });

  test('a distinct extra stroke fails count only after all components match',
      () {
    const language = HandwritingLanguage.english;
    final a =
        fixture(StrokeRule.find('A', language)!, const Size.square(300), 32);
    final result =
        validator.validate(target: 'A', language: language, strokes: [
      ...a,
      [const Offset(83, 264), const Offset(246, 264)]
    ]);
    expect(result.issue, StrokeIssue.extra, reason: result.diagnostics);
    expect(result.countStatus, StrokeCheckStatus.failed);
  });

  test('unidentifiable and blank input cannot produce order feedback', () {
    for (final strokes in <List<List<Offset>>>[
      [],
      [
        [Offset.zero]
      ]
    ]) {
      final result = validator.validate(
          target: 'A', language: HandwritingLanguage.english, strokes: strokes);
      expect(result.orderStatus, StrokeCheckStatus.uncertain);
      expect(result.issue, isNull);
    }
  });

  test('advisory D accepts either component order without a confirmed pass',
      () {
    const language = HandwritingLanguage.english;
    final rule = StrokeRule.find('D', language)!;
    final d = fixture(rule, const Size.square(300), 32);
    final result = validator.validate(
        target: 'D', language: language, strokes: d.reversed.toList());
    expect(rule.expectedCounts, {1, 2});
    expect(result.detected, [
      [1],
      [0]
    ]);
    expect(result.orderStatus, StrokeCheckStatus.unverified);
    expect(result.isValid, isTrue);
  });
}
