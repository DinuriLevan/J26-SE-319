import 'package:akurin/features/handwriting/services/handwriting_classifier.dart';
import 'package:akurin/features/handwriting/services/handwriting_image_preprocessor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const categories = [
    (HandwritingModelType.englishUppercase, 'english_uppercase', 26, 'A'),
    (HandwritingModelType.englishLowercase, 'english_lowercase', 26, 'a'),
    (HandwritingModelType.sinhala, 'sinhala', 36, 'අ'),
  ];

  for (final (category, stem, count, firstLabel) in categories) {
    test('${category.name} loads its model and labels from the asset bundle',
        () async {
      const directory = 'assets/models/handwriting';
      expect(category.modelAsset, '$directory/${stem}_model.tflite');
      expect(category.labelsAsset, '$directory/${stem}_labels.txt');

      final model = await rootBundle.load(category.modelAsset);
      expect(
          String.fromCharCodes(model.buffer.asUint8List(
            model.offsetInBytes + 4,
            4,
          )),
          'TFL3');
      final labels = (await rootBundle.loadString(category.labelsAsset))
          .trim()
          .split(RegExp(r'\r?\n'));
      expect(labels, hasLength(count));
      expect(labels.toSet(), hasLength(count));
      expect(labels.first, firstLabel);
    });
  }

  test('failed asset initialization can be retried with a child-safe error',
      () async {
    final bundle = _MissingModelBundle();
    final classifier = HandwritingClassifier(assetBundle: bundle);
    addTearDown(classifier.dispose);

    for (var attempt = 0; attempt < 2; attempt++) {
      await expectLater(
        classifier.predict(
          modelType: HandwritingModelType.sinhala,
          handwriting: PreprocessedHandwriting(
            rgbBytes: Uint8List(0),
            width: 0,
            height: 0,
          ),
          expectedCharacter: 'අ',
        ),
        throwsA(isA<HandwritingClassifierException>().having(
          (error) => error.message,
          'message',
          'Handwriting recognition is unavailable right now.',
        )),
      );
    }
    expect(bundle.requests,
        List.filled(2, HandwritingModelType.sinhala.modelAsset));
  });
}

class _MissingModelBundle extends CachingAssetBundle {
  final requests = <String>[];

  @override
  Future<ByteData> load(String key) async {
    requests.add(key);
    throw StateError('Missing test asset: $key');
  }
}
