import 'dart:io';
import 'package:akurin/features/handwriting/data/sinhala_strokes.dart';
import 'package:akurin/features/handwriting/services/handwriting_image_preprocessor.dart';
import 'package:akurin/features/handwriting/sinhala_handwriting_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'sinhala_attempts.dart';
import 'sinhala_followup_attempts.dart';
import 'sinhala_evening_attempts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final folder = Platform.environment['SINHALA_REPLAY_DIR'];
  test('export Sinhala RGB evaluation inputs', () async {
    final out = Directory(folder!)..createSync(recursive: true);
    Future<void> save(String key, List<List<Offset>> paths) async {
      final image = await const HandwritingImagePreprocessor()
          .preprocessStrokes(
              strokes: paths,
              sourceSize: const Size(360, 460),
              outputStrokeWidth: 9);
      File('${out.path}/$key.rgb').writeAsBytesSync(image.rgbBytes);
    }

    for (final letter in sinhalaLearningCharacters) {
      final paths = [
        for (final stroke in sinhalaStrokes[letter]!.strokes)
          for (final m
              in stroke.buildPath(const Size(300, 400)).computeMetrics())
            [
              for (double t = 0; t < m.length; t += 2)
                m.getTangentForOffset(t)!.position,
              m.getTangentForOffset(m.length)!.position
            ]
      ];
      await save('demo_${letter.codeUnitAt(0)}', paths);
      final longest = paths.reduce((a, b) => a.length > b.length ? a : b);
      await save('partial_${letter.codeUnitAt(0)}',
          [longest.take((longest.length * .5).ceil()).toList()]);
    }
    for (final (name, group) in [
      ('first', sinhalaAttempts),
      ('evening', eveningAttempts),
      ('follow', followupAttempts)
    ]) {
      for (final entry in group.entries) {
        await save('${name}_${entry.key.codeUnitAt(0)}', entry.value);
      }
    }
  }, skip: folder == null);
}
