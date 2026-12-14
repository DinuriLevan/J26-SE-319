import 'dart:ui';
import 'package:akurin/features/handwriting/models/character_stroke_definition.dart';
import 'package:akurin/features/handwriting/services/handwriting_formation_validator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'letter_samples.dart';

void main() {
  void check(String letter, String description, Writing paths, bool accept) {
    test('$letter $description', () {
      final result = const HandwritingFormationValidator().validate(
          target: letter,
          language: HandwritingLanguage.english,
          strokes: paths,
          sourceSize: const Size(300, 400));
      expect(result.formationCorrect, accept, reason: result.failureReason);
      expect(result.finalCorrect(recognitionCorrect: true), accept);
      expect(result.finalCorrect(recognitionCorrect: false), isFalse);
    });
  }

  for (final e in samples.entries) {
    check(e.key, 'normal', e.value.$1, true);
    check(e.key, 'malformed despite successful recognition', e.value.$2, false);
  }
  check('Q', 'irregular with gap', [oval.sublist(1), tail], true);
  check(
      'Q',
      'tail first',
      [
        const [Offset(173, 211), Offset(239, 292)],
        oval
      ],
      true);
  check('Q', 'reverse oval', [oval.reversed.toList(), tail], true);
  check(
      'Q',
      'continuous',
      [
        [...oval.skip(10), ...oval.take(11), const Offset(267, 282)]
      ],
      true);
  check('Q', 'missing tail', [oval], false);
  check('Q', 'extra line', [oval, tail, bar], false);
  check('Q', 'scribble', [ess, tail], false);
  check('S', 'reverse traversal', [ess.reversed.toList()], true);
  check(
      'S',
      'angular',
      [
        [
          for (final i in [0, 3, 5, 7, 9, 11, 13, 15, 18, 20, 21]) ess[i]
        ]
      ],
      true);
  check('S', 'C', [oval.sublist(0, 11)], false);
  check(
      'S',
      'Z',
      const [
        [Offset(60, 60), Offset(240, 60), Offset(60, 300), Offset(240, 300)]
      ],
      false);
  check('S', 'extra stroke', [ess, bar], false);
  check(
      'S',
      'backwards Z',
      const [
        [Offset(240, 60), Offset(60, 60), Offset(240, 300), Offset(60, 300)]
      ],
      false);
  check(
      'n',
      'rounded symmetric',
      const [
        [
          Offset(60, 260),
          Offset(60, 150),
          Offset(90, 95),
          Offset(150, 75),
          Offset(210, 95),
          Offset(240, 150),
          Offset(240, 260)
        ]
      ],
      true);
  check(
      'n',
      'continuous',
      [
        [...arch.first, ...arch.last]
      ],
      true);
  check(
      'n',
      'continuous mirrored',
      reflected([
        [...arch.first, ...arch.last]
      ]),
      false);
  for (final c in ['X', 'x']) {
    check(c, 'order', cross.reversed.toList(), true);
    check(
        c,
        'retraced',
        [
          [...cross.first, const Offset(231, 292), cross.first.last],
          cross.last
        ],
        true);
    check(
        c,
        'split',
        [
          cross.first.take(2).toList(),
          cross.first.skip(1).toList(),
          cross.last
        ],
        true);
    check(c, 'horizontal', [...cross, bar], false);
    check(c, 'vertical', [...cross, upright], false);
    check(c, 'plus', [bar, upright], false);
    check(
        c,
        'branch',
        [
          ...cross,
          const [Offset(148, 193), Offset(241, 232)]
        ],
        false);
  }
}
