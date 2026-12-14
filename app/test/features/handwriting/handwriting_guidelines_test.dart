import 'dart:ui' as ui;

import 'package:akurin/features/handwriting/screens/handwriting_practice_screen.dart';
import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/services/handwriting_image_preprocessor.dart';
import 'package:akurin/features/handwriting/sinhala_handwriting_screen.dart';
import 'package:akurin/features/handwriting/widgets/handwriting_guideline_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('guidelines have accessible contrast against the white pad', () {
    for (final color in [
      HandwritingGuidelinePainter.primaryColor,
      HandwritingGuidelinePainter.baselineColor
    ]) {
      expect(1.05 / (color.computeLuminance() + .05), greaterThanOrEqualTo(3));
    }
    expect(HandwritingGuidelineConfig.sinhala.positions, [.35, .65]);
    expect(HandwritingGuidelineConfig.sinhala.dashedIndex, isNull);
  });
  for (final type in HandwritingModelType.values) {
    final letters = switch (type) {
      HandwritingModelType.englishUppercase =>
        'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''),
      HandwritingModelType.englishLowercase =>
        'abcdefghijklmnopqrstuvwxyz'.split(''),
      HandwritingModelType.sinhala => sinhalaLearningCharacters,
    };
    testWidgets('${type.name} selects guides for every requested letter',
        (tester) async {
      for (final letter in letters) {
        await tester.pumpWidget(MaterialApp(
            home: HandwritingPracticeScreen(
          key: ValueKey(letter),
          character: letter,
          modelType: type,
        )));
        final background = tester.widget<RuledHandwritingBackground>(
            find.byType(RuledHandwritingBackground));
        expect(
            background.layout.name,
            switch (type) {
              HandwritingModelType.englishUppercase => 'uppercase',
              HandwritingModelType.englishLowercase => 'lowercase',
              HandwritingModelType.sinhala => 'sinhala',
            });
        expect(find.byType(RuledHandwritingBackground), findsOneWidget);
      }
    });
  }

  testWidgets('clear preserves guides and capture outside guides',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: HandwritingPracticeScreen(
            character: 'a', modelType: HandwritingModelType.englishLowercase)));
    final canvas = find.byKey(const ValueKey('handwriting-practice-canvas'));
    final rect = tester.getRect(canvas);
    final pen = await tester.startGesture(rect.topLeft + const Offset(24, 24));
    await pen.moveTo(rect.topRight + const Offset(-24, 30));
    await pen.up();
    await tester.pump();
    final clear = find.text('Clear and Try Again');
    expect(
        tester
            .widget<OutlinedButton>(
                find.ancestor(of: clear, matching: find.byType(OutlinedButton)))
            .onPressed,
        isNotNull);
    await tester.tap(clear);
    await tester.pump();
    expect(find.byType(RuledHandwritingBackground), findsOneWidget);
    expect(
        tester
            .widget<OutlinedButton>(
                find.ancestor(of: clear, matching: find.byType(OutlinedButton)))
            .onPressed,
        isNull);
  });

  testWidgets('showing feedback does not move the ruled canvas',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: HandwritingPracticeScreen(
            character: 'ක', modelType: HandwritingModelType.sinhala)));
    final canvas = find.byKey(const ValueKey('handwriting-practice-canvas'));
    final before = tester.getRect(canvas);
    await tester.tap(find.byKey(const ValueKey('handwriting-submit')));
    await tester.pump();
    expect(find.text('Write the letter first.'), findsWidgets);
    expect(tester.getRect(canvas), before);
    expect(find.byType(RuledHandwritingBackground), findsOneWidget);
  });

  for (final size in [const Size(240, 300), const Size(360, 480)]) {
    testWidgets('visual guides stay outside exported strokes at $size',
        (tester) async {
      final inkKey = GlobalKey();
      final visualKey = GlobalKey();
      const preprocessor = HandwritingImagePreprocessor();
      final strokes = [
        [const Offset(80, 80), const Offset(120, 210)]
      ];
      final before = (await tester.runAsync(() =>
          preprocessor.preprocessStrokes(strokes: strokes, sourceSize: size)))!;
      Future<List<int>> pixels(GlobalKey key) async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        try {
          return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
              .buffer
              .asUint8List();
        } finally {
          image.dispose();
        }
      }

      for (final ink in [false, true]) {
        for (final layout in HandwritingGuidelineLayout.values) {
          await tester.pumpWidget(MaterialApp(
              home: Center(
                  child: SizedBox(
            width: size.width,
            height: size.height,
            child: RepaintBoundary(
                key: visualKey,
                child: RuledHandwritingBackground(
                  layout: layout,
                  child: RepaintBoundary(
                      key: inkKey,
                      child: CustomPaint(
                        painter: _Ink(ink),
                      )),
                )),
          ))));
          await tester.pump();
          final captured = (await tester.runAsync(() => pixels(inkKey)))!;
          final visual = (await tester.runAsync(() => pixels(visualKey)))!;
          expect(visual, isNot(orderedEquals(captured)));
          if (!ink) {
            final config = HandwritingGuidelineConfig.forLayout(layout);
            for (var line = 0; line < config.positions.length; line++) {
              // Sample inside a solid line at its responsive vertical position.
              if (line == config.dashedIndex) {
                continue;
              }
              final y = (size.height * config.positions[line]).floor();
              final pixel = (y * size.width.toInt() + size.width ~/ 2) * 4;
              final expected = line == config.baselineIndex
                  ? HandwritingGuidelinePainter.baselineColor
                  : HandwritingGuidelinePainter.primaryColor;
              expect(visual.sublist(pixel, pixel + 3), [
                (expected.r * 255).round(),
                (expected.g * 255).round(),
                (expected.b * 255).round(),
              ]);
            }
            expect([for (int i = 3; i < captured.length; i += 4) captured[i]],
                everyElement(0));
            await expectLater(
                preprocessor.preprocessStrokes(strokes: [], sourceSize: size),
                throwsA(isA<HandwritingPreprocessingException>()));
          }
          final after = (await tester.runAsync(() => preprocessor
              .preprocessStrokes(strokes: strokes, sourceSize: size)))!;
          expect(after.rgbBytes, orderedEquals(before.rgbBytes));
        }
      }
    });
  }
}

class _Ink extends CustomPainter {
  const _Ink(this.visible);
  final bool visible;
  @override
  void paint(Canvas canvas, Size size) {
    if (visible) {
      canvas.drawLine(
          const Offset(80, 80),
          const Offset(120, 210),
          Paint()
            ..color = Colors.black
            ..strokeWidth = 8);
    }
  }

  @override
  bool shouldRepaint(_Ink oldDelegate) => visible != oldDelegate.visible;
}
