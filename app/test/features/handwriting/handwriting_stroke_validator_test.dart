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
  test('exact 88-character stroke-rule coverage', () {
    const upperPreferred = <String, int>{
      'A': 3,
      'B': 3,
      'C': 1,
      'D': 2,
      'E': 4,
      'F': 3,
      'G': 2,
      'H': 3,
      'I': 3,
      'J': 2,
      'K': 3,
      'L': 2,
      'M': 4,
      'N': 3,
      'O': 1,
      'P': 2,
      'Q': 2,
      'R': 3,
      'S': 1,
      'T': 2,
      'U': 1,
      'V': 1,
      'W': 1,
      'X': 2,
      'Y': 3,
      'Z': 1,
    };
    const lowerPreferred = <String, int>{
      'a': 1,
      'b': 1,
      'c': 1,
      'd': 1,
      'e': 1,
      'f': 2,
      'g': 1,
      'h': 1,
      'i': 2,
      'j': 2,
      'k': 3,
      'l': 1,
      'm': 1,
      'n': 1,
      'o': 1,
      'p': 1,
      'q': 1,
      'r': 1,
      's': 1,
      't': 2,
      'u': 1,
      'v': 1,
      'w': 1,
      'x': 2,
      'y': 2,
      'z': 1,
    };
    const sinhalaPreferred = <String, int>{
      'අ': 1,
      'ආ': 2,
      'ඇ': 2,
      'ඈ': 2,
      'ඉ': 1,
      'ඊ': 3,
      'උ': 1,
      'ඌ': 2,
      'එ': 2,
      'ඒ': 3,
      'ඔ': 1,
      'ඕ': 1,
      'ක': 1,
      'ග': 1,
      'ච': 2,
      'ජ': 1,
      'ට': 1,
      'ඩ': 2,
      'ණ': 2,
      'ත': 1,
      'ථ': 1,
      'ද': 1,
      'ධ': 1,
      'න': 1,
      'ප': 1,
      'බ': 1,
      'ම': 1,
      'ය': 1,
      'ර': 1,
      'ල': 2,
      'ව': 1,
      'ශ': 1,
      'ෂ': 1,
      'ස': 2,
      'හ': 1,
      'ළ': 1,
    };
    for (final entry in upperPreferred.entries) {
      final rule = StrokeRule.find(entry.key, HandwritingLanguage.english)!;
      expect(rule.preferredPhysicalCount, entry.value,
          reason: 'uppercase ${entry.key}');
      expect(rule.countEnforced, isTrue);
      expect(rule.orderEnforced, entry.value > 1,
          reason: 'uppercase ${entry.key}');
      expect(rule.sequences, isNotEmpty);
    }
    for (final entry in lowerPreferred.entries) {
      final rule = StrokeRule.find(entry.key, HandwritingLanguage.english)!;
      expect(rule.preferredPhysicalCount, entry.value,
          reason: 'lowercase ${entry.key}');
      expect(rule.countEnforced, isTrue);
      expect(rule.orderEnforced, entry.value > 1,
          reason: 'lowercase ${entry.key}');
      expect(rule.sequences, isNotEmpty);
    }
    for (final entry in sinhalaPreferred.entries) {
      final rule = StrokeRule.find(entry.key, HandwritingLanguage.sinhala)!;
      expect(rule.preferredPhysicalCount, entry.value,
          reason: 'Sinhala ${entry.key}');
      expect(rule.countEnforced, isTrue);
      expect(rule.orderEnforced, entry.value > 1,
          reason: 'Sinhala ${entry.key}');
      expect(rule.sequences, isNotEmpty);
    }
    expect(
      upperPreferred.length + lowerPreferred.length + sinhalaPreferred.length,
      88,
    );
  });
  test('supplied alternative physical counts are represented', () {
    const upperAlternatives = <String, Set<int>>{
      'A': {2, 3},
      'D': {1, 2},
      'G': {1, 2},
      'I': {1, 3},
      'J': {1, 2},
      'K': {2, 3},
      'L': {1, 2},
      'M': {1, 2, 3, 4},
      'N': {1, 2, 3},
      'P': {1, 2},
      'R': {1, 2, 3},
      'V': {1, 2},
      'W': {1, 2, 3, 4},
      'Y': {2, 3},
      'Z': {1, 2, 3},
    };
    for (final entry in upperAlternatives.entries) {
      final rule = StrokeRule.find(entry.key, HandwritingLanguage.english)!;
      expect(rule.acceptedPhysicalCounts, entry.value,
          reason: 'uppercase alternative ${entry.key}');
    }
    const lowerAlternatives = <String, Set<int>>{
      'a': {1, 2},
      'b': {1, 2},
      'd': {1, 2},
      'g': {1, 2},
      'h': {1, 2},
      'm': {1, 2, 3},
      'n': {1, 2},
      'p': {1, 2},
      'q': {1, 2},
      'r': {1, 2},
      'u': {1, 2},
      'v': {1, 2},
      'w': {1, 2, 3, 4},
      'y': {1, 2},
      'z': {1, 2, 3},
    };
    for (final entry in lowerAlternatives.entries) {
      final rule = StrokeRule.find(entry.key, HandwritingLanguage.english)!;
      expect(rule.acceptedPhysicalCounts, entry.value,
          reason: 'lowercase alternative ${entry.key}');
    }
    expect(
      StrokeRule.find('ඕ', HandwritingLanguage.sinhala)!.acceptedPhysicalCounts,
      {1, 2},
    );
    expect(
      StrokeRule.find('ෂ', HandwritingLanguage.sinhala)!.acceptedPhysicalCounts,
      {1, 2},
    );
  });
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
          expect(taught.logicalCount, rule.logicalCount,
              reason: taught.diagnostics);
          final reversedDirection = validator.validate(
              target: target,
              language: language,
              strokes:
                  strokes.map((stroke) => stroke.reversed.toList()).toList());
          expect(reversedDirection.countStatus, taught.countStatus);
          expect(reversedDirection.orderStatus, taught.orderStatus);
          if (rule.orderEnforced && rule.sequences.first.length > 1) {
            expect(taught.orderStatus, StrokeCheckStatus.passed);
            final reordered = validator.validate(
                target: target,
                language: language,
                strokes: [strokes.last, ...strokes.take(strokes.length - 1)]);
            expect(reordered.issue, StrokeIssue.order,
                reason: reordered.diagnostics);
            expect(reordered.countStatus, StrokeCheckStatus.passed);
          } else if (rule.logicalCount == 1 ||
              rule.sequences.first.length == 1) {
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

  test('D actively rejects a confidently identified reversed component order',
      () {
    const language = HandwritingLanguage.english;
    final rule = StrokeRule.find('D', language)!;
    final d = fixture(rule, const Size.square(300), 32);
    final result = validator.validate(
        target: 'D', language: language, strokes: d.reversed.toList());
    expect(rule.expectedCounts, {1, 2});
    expect(result.orderStatus, StrokeCheckStatus.failed);
    expect(result.issue, StrokeIssue.order);
    expect(result.isValid, isFalse);
  });
}
