import 'dart:ui';

import '../models/handwriting_prediction.dart';
import 'handwriting_classifier.dart';
import 'handwriting_image_preprocessor.dart';

/// Retry uncertain reads with the thinner pen seen in the processed Sinhala
/// samples (10th percentile about 6 px). Never use the prompt as a tie-breaker.
Future<({HandwritingPrediction prediction, PreprocessedHandwriting image})?>
    retrySinhalaRead({
  required HandwritingPrediction first,
  required List<List<Offset>> strokes,
  required Size size,
  required HandwritingClassifierClient classifier,
  required String expectedCharacter,
}) async {
  const threshold = HandwritingClassifier.confidenceThreshold;
  if (first.confidence >= threshold) return null;
  final image = await const HandwritingImagePreprocessor().preprocessStrokes(
    strokes: strokes,
    sourceSize: size,
    outputStrokeWidth: 6,
  );
  final second = await classifier.predict(
    modelType: HandwritingModelType.sinhala,
    handwriting: image,
    expectedCharacter: expectedCharacter,
  );
  if (second.character != first.character || second.confidence < threshold) {
    return null;
  }
  return (prediction: second, image: image);
}
