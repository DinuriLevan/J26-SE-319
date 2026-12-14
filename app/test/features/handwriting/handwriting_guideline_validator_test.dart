import 'dart:ui';
import 'package:akurin/features/handwriting/services/handwriting_guideline_validator.dart';
import 'package:akurin/features/handwriting/sinhala_handwriting_screen.dart';
import 'package:akurin/features/handwriting/widgets/handwriting_guideline_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validator = HandwritingGuidelineValidator();
  for (final (layout, letters) in [
    (
      HandwritingGuidelineLayout.uppercase,
      'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('')
    ),
    (
      HandwritingGuidelineLayout.lowercase,
      'abcdefghijklmnopqrstuvwxyz'.split('')
    ),
    (HandwritingGuidelineLayout.sinhala, sinhalaLearningCharacters),
  ]) {
    for (final letter in letters) {
      test('${layout.name} $letter placement at two canvas sizes', () {
        for (final size in [const Size(240, 300), const Size(360, 480)]) {
          final lines = HandwritingGuidelineConfig.forLayout(layout).positions;
          final isLower = layout == HandwritingGuidelineLayout.lowercase;
          final start = lines[isLower ? 1 : 0] * size.height;
          final end = lines[isLower ? 2 : lines.length - 1] * size.height;
          final gap = end - start;
          var top = 0.0;
          var bottom = 1.0;
          if (isLower) {
            if ('bdhklft'.contains(letter)) top = letter == 't' ? -.55 : -.85;
            if ('gjpqy'.contains(letter)) bottom = 1.8;
          } else if (layout == HandwritingGuidelineLayout.sinhala) {
            if ('ඊඑඒඔඕචජටඩථධබරව'.contains(letter)) top = -.45;
            if ('අආඇඈඉඊඋඌදලළ'.contains(letter)) bottom = 1.55;
          }
          GuidelineResult check(double shift, double scale,
              {bool dot = true, double? replaceTop, double? replaceBottom}) {
            Offset at(double x, double y) =>
                Offset(size.width * x, start + (y * scale + shift) * gap);
            return validator.validate(
                target: letter,
                layout: layout,
                canvasSize: size,
                strokes: [
                  [
                    at(.4, replaceTop ?? top),
                    at(.4, .25),
                    at(.6, .65),
                    at(.55, replaceBottom ?? bottom)
                  ],
                  if (dot && isLower && 'ij'.contains(letter)) [at(.4, -.65)],
                ]);
          }

          final normal = check(0, 1);
          expect(normal.isValid, isTrue, reason: normal.diagnostics);
          if (letter == 'ණ') {
            expect(normal.diagnostics, contains('verification=pending'));
            return;
          }
          expect(check(.08, 1).isValid, isTrue);
          expect(check(-.08, 1).isValid, isTrue);
          expect(check(-.55, 1).isValid, isFalse);
          expect(check(.55, 1).isValid, isFalse);
          expect(check(.2, .35).isValid, isFalse);
          expect(check(0, 1.85).isValid, isFalse);
          if (top < 0) expect(check(0, 1, replaceTop: 0).isValid, isFalse);
          if (bottom > 1) {
            expect(check(0, 1, replaceBottom: 1).isValid, isFalse);
          }
          if (isLower && 'ij'.contains(letter)) {
            expect(check(0, 1, dot: false).issue, GuidelineIssue.dot);
          }
        }
      });
    }
  }

  test('blank canvas fails placement', () {
    expect(
        validator.validate(
            target: 'A',
            layout: HandwritingGuidelineLayout.uppercase,
            canvasSize: const Size(240, 300),
            strokes: []).isValid,
        isFalse);
  });
}
