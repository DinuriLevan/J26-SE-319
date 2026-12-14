import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/handwriting_prediction.dart';
import '../models/prediction_score.dart';
import 'handwriting_debug_config.dart';
import 'handwriting_image_preprocessor.dart';

enum HandwritingModelType {
  englishUppercase,
  englishLowercase,
  sinhala,
}

extension HandwritingModelTypeAssets on HandwritingModelType {
  static const _assetDirectory = 'assets/models/handwriting';

  String get _assetStem => switch (this) {
        HandwritingModelType.englishUppercase => 'english_uppercase',
        HandwritingModelType.englishLowercase => 'english_lowercase',
        HandwritingModelType.sinhala => 'sinhala',
      };

  String get modelAsset => '$_assetDirectory/${_assetStem}_model.tflite';
  String get labelsAsset => '$_assetDirectory/${_assetStem}_labels.txt';

  /// Matches the median ink width measured in each processed training set.
  /// This affects only the clean off-screen image supplied to TFLite.
  double get modelInputStrokeWidth => switch (this) {
        HandwritingModelType.englishLowercase =>
          HandwritingImagePreprocessor.englishLowercaseModelStrokeWidth,
        // Sinhala median estimated ink width is 8.75 px at 224x224.
        HandwritingModelType.sinhala => 9,
        HandwritingModelType.englishUppercase =>
          HandwritingImagePreprocessor.modelStrokeWidth,
      };
}

class HandwritingClassifierException implements Exception {
  const HandwritingClassifierException(this.message);

  final String message;

  @override
  String toString() => 'HandwritingClassifierException: $message';
}

abstract interface class HandwritingClassifierClient {
  Future<HandwritingPrediction> predict({
    required HandwritingModelType modelType,
    required PreprocessedHandwriting handwriting,
    required String expectedCharacter,
  });

  void dispose();
}

class HandwritingClassifier implements HandwritingClassifierClient {
  HandwritingClassifier({AssetBundle? assetBundle})
      : _assetBundle = assetBundle ?? rootBundle;

  static const double confidenceThreshold = 0.70;

  final AssetBundle _assetBundle;
  final Map<HandwritingModelType, _LoadedHandwritingModel> _loadedModels = {};
  final Map<HandwritingModelType, Future<_LoadedHandwritingModel>>
      _loadingModels = {};
  bool _disposed = false;

  @override
  Future<HandwritingPrediction> predict({
    required HandwritingModelType modelType,
    required PreprocessedHandwriting handwriting,
    required String expectedCharacter,
  }) async {
    if (_disposed) {
      throw const HandwritingClassifierException(
        'The handwriting recognizer has already been closed.',
      );
    }

    final model = await _modelFor(modelType);
    if (_disposed) {
      throw const HandwritingClassifierException(
        'Handwriting recognition is unavailable right now.',
      );
    }
    if (!model.labels.contains(expectedCharacter)) {
      throw HandwritingClassifierException(
        'Recognition is not available for “$expectedCharacter” yet.',
      );
    }
    if (HandwritingDebugConfig.enabled) {
      debugPrint(
        '[Handwriting debug] Selected model: ${modelType.name} '
        '(${modelType.modelAsset})',
      );
    }

    try {
      if (handwriting.width != model.inputWidth ||
          handwriting.height != model.inputHeight ||
          handwriting.rgbBytes.length !=
              model.inputWidth * model.inputHeight * 3) {
        throw StateError(
          'Input shape mismatch: expected ${model.inputShape}, received '
          '${handwriting.width}×${handwriting.height} with '
          '${handwriting.rgbBytes.length} RGB bytes.',
        );
      }
      final inputBytes = model.inputType == TensorType.float32
          ? _floatInputBytes(handwriting.rgbBytes)
          : handwriting.rgbBytes;
      model.interpreter.getInputTensor(0).data = inputBytes;
      model.interpreter.invoke();
      final rawScores = _readOutputScores(model);
      var predictedIndex = 0;
      for (var index = 1; index < rawScores.length; index++) {
        if (rawScores[index] > rawScores[predictedIndex]) {
          predictedIndex = index;
        }
      }
      final rankedIndices = List<int>.generate(
          rawScores.length, (index) => index)
        ..sort((left, right) => rawScores[right].compareTo(rawScores[left]));
      final topPredictions = rankedIndices
          .take(5)
          .map(
            (index) => PredictionScore(
              character: model.labels[index],
              confidence: rawScores[index],
              index: index,
            ),
          )
          .toList(growable: false);
      final prediction = HandwritingPrediction(
        character: model.labels[predictedIndex],
        confidence: rawScores[predictedIndex],
        predictedIndex: predictedIndex,
        rawScores: List<double>.unmodifiable(rawScores),
        topPredictions: List<PredictionScore>.unmodifiable(topPredictions),
      );
      if (HandwritingDebugConfig.enabled) {
        _logDebugInference(
          target: expectedCharacter,
          modelType: modelType,
          model: model,
          prediction: prediction,
          handwriting: handwriting,
        );
      }
      return prediction;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[Handwriting] SelectedModelType=${modelType.name} '
            'ModelAssetPath=${modelType.modelAsset} InferenceError=$error');
        debugPrintStack(stackTrace: stackTrace);
      }
      throw const HandwritingClassifierException(
        'The handwriting could not be checked. Please try again.',
      );
    }
  }

  void _logDebugInference({
    required String target,
    required HandwritingModelType modelType,
    required _LoadedHandwritingModel model,
    required HandwritingPrediction prediction,
    required PreprocessedHandwriting handwriting,
  }) {
    final targetIndex = model.labels.indexOf(target);
    final targetProbability = prediction.rawScores[targetIndex];
    final topScores = <String>[];
    for (var index = 0; index < prediction.topPredictions.length; index++) {
      final score = prediction.topPredictions[index];
      topScores.add(
        '${index + 1}. ${score.character} = '
        '${(score.confidence * 100).toStringAsFixed(2)}%',
      );
    }
    final diagnosticPairs = switch (modelType) {
      HandwritingModelType.englishUppercase => const [('S', 'C')],
      HandwritingModelType.englishLowercase => const [
          ('b', 'd'),
          ('s', 'c'),
          ('p', 'q'),
        ],
      HandwritingModelType.sinhala => const <(String, String)>[],
    };
    final confusionScores = StringBuffer();
    for (final (firstCharacter, secondCharacter) in diagnosticPairs) {
      final firstIndex = model.labels.indexOf(firstCharacter);
      final secondIndex = model.labels.indexOf(secondCharacter);
      if (firstIndex < 0 || secondIndex < 0) continue;
      confusionScores
        ..writeln(
          '$firstCharacter score [index $firstIndex] = '
          '${prediction.rawScores[firstIndex].toStringAsFixed(6)}',
        )
        ..writeln(
          '$secondCharacter score [index $secondIndex] = '
          '${prediction.rawScores[secondIndex].toStringAsFixed(6)}',
        );
    }
    var minimumInput = 255;
    var maximumInput = 0;
    for (final value in handwriting.rgbBytes) {
      if (value < minimumInput) minimumInput = value;
      if (value > maximumInput) maximumInput = value;
    }
    if (modelType == HandwritingModelType.sinhala) {
      String unicode(String value) => value.runes
          .map((r) => 'U+${r.toRadixString(16).padLeft(4, '0').toUpperCase()}')
          .join(' ');
      debugPrint('[Sinhala] ModelAssetPath=${modelType.modelAsset} '
          'ModelSha256=${model.modelSha256} '
          'TargetUnicode=${unicode(target)} PredictedUnicode=${unicode(prediction.character)} '
          'TargetClassIndex=$targetIndex TargetProbability=${targetProbability.toStringAsFixed(6)} '
          'PredictedClassIndex=${prediction.predictedIndex} '
          'ConfidenceThreshold=${confidenceThreshold.toStringAsFixed(2)} '
          'ModelLabelCount=${model.labels.length} '
          'ModelInputShape=${model.inputShape} ModelOutputShape=${model.outputShape} '
          'InputDataType=${model.inputType.name} OutputDataType=${model.outputType.name} '
          'InputPixelRange=$minimumInput..$maximumInput ModelInputPixelRange=0..255 '
          'Top5Predictions=${topScores.join(', ')}');
    }
    debugPrint(
      '[Handwriting debug]\n'
      'Target: $target\n'
      'Model: ${modelType.name}\n'
      'Input: ${model.inputShape} ${model.inputType.name}\n'
      'Input quantization: scale=${model.inputQuantizationScale}, '
      'zeroPoint=${model.inputQuantizationZeroPoint}\n'
      'Input range: $minimumInput..$maximumInput\n'
      'Output: ${model.outputShape} ${model.outputType.name}\n'
      'Labels (${model.labels.length}): '
      '${model.labels.indexed.map((entry) => '${entry.$1}->${entry.$2}').join(', ')}\n'
      'Prediction: ${prediction.character} '
      '(${(prediction.confidence * 100).toStringAsFixed(2)}%)\n'
      '${confusionScores}Top predictions:\n${topScores.join('\n')}',
    );
  }

  Uint8List _floatInputBytes(Uint8List rgbBytes) {
    // The supplied models contain their own x / 127.5 - 1 rescaling layer,
    // so the FLOAT32 tensor receives RGB pixel values in the 0..255 range.
    final values = Float32List(rgbBytes.length);
    for (var index = 0; index < rgbBytes.length; index++) {
      values[index] = rgbBytes[index].toDouble();
    }
    return values.buffer.asUint8List();
  }

  List<double> _readOutputScores(_LoadedHandwritingModel model) {
    final tensor = model.interpreter.getOutputTensor(0);
    final bytes = tensor.data;
    if (model.outputType == TensorType.float32) {
      final data = ByteData.sublistView(bytes);
      return List<double>.generate(
        model.outputClasses,
        (index) => data.getFloat32(index * 4, Endian.host),
        growable: false,
      );
    }
    if (model.outputType == TensorType.uint8) {
      final parameters = tensor.params;
      return List<double>.generate(
        model.outputClasses,
        (index) => (bytes[index] - parameters.zeroPoint) * parameters.scale,
        growable: false,
      );
    }
    throw HandwritingClassifierException(
      'Unsupported model output type: ${model.outputType}.',
    );
  }

  Future<_LoadedHandwritingModel> _modelFor(
    HandwritingModelType modelType,
  ) async {
    final loaded = _loadedModels[modelType];
    if (loaded != null) return loaded;

    final existingLoad = _loadingModels[modelType];
    if (existingLoad != null) return existingLoad;

    final load = _loadModel(modelType);
    _loadingModels[modelType] = load;
    try {
      final model = await load;
      if (_disposed) {
        model.interpreter.close();
        throw const HandwritingClassifierException(
          'The handwriting recognizer was closed while loading.',
        );
      }
      _loadedModels[modelType] = model;
      return model;
    } finally {
      _loadingModels.remove(modelType);
    }
  }

  Future<_LoadedHandwritingModel> _loadModel(
    HandwritingModelType modelType,
  ) async {
    Interpreter? interpreter;
    var stage = 'MissingModelAsset';
    var modelAssetLoaded = false;
    var labelsAssetLoaded = false;
    try {
      final modelData = await _assetBundle.load(modelType.modelAsset);
      modelAssetLoaded = true;
      stage = 'MissingLabelsAsset';
      final labelsText = await _assetBundle.loadString(modelType.labelsAsset);
      labelsAssetLoaded = true;
      final labels = labelsText
          .split(RegExp(r'\r?\n'))
          .map((label) => label.trim())
          .where((label) => label.isNotEmpty)
          .toList(growable: false);

      stage = 'InterpreterInitializationFailure';
      // Load bytes separately so asset lookup and native initialization errors
      // can be diagnosed independently. Use the same bundle for both assets.
      final modelBytes = modelData.buffer.asUint8List(
        modelData.offsetInBytes,
        modelData.lengthInBytes,
      );
      final modelSha256 = sha256.convert(modelBytes).toString();
      interpreter = Interpreter.fromBuffer(modelBytes);
      stage = 'TensorShapeMismatch';
      final inputs = interpreter.getInputTensors();
      final outputs = interpreter.getOutputTensors();
      if (inputs.length != 1 || outputs.length != 1) {
        throw StateError(
          'Expected one input and one output, got ${inputs.length} and '
          '${outputs.length}.',
        );
      }

      final input = inputs.single;
      final output = outputs.single;
      if (kDebugMode) {
        debugPrint('[Handwriting] SelectedModelType=${modelType.name} '
            'ModelAssetPath=${modelType.modelAsset} '
            'LabelsAssetPath=${modelType.labelsAsset} '
            'ModelAssetLoaded=true LabelsAssetLoaded=true '
            'InterpreterInitialized=true '
            'ModelSha256=$modelSha256 '
            'InputTensorShape=${input.shape} InputTensorType=${input.type.name} '
            'OutputTensorShape=${output.shape} OutputTensorType=${output.type.name} '
            'LabelCount=${labels.length}');
      }
      const size = HandwritingImagePreprocessor.defaultOutputSize;
      const expectedInput = [1, size, size, 3];
      if (!listEquals(input.shape, expectedInput)) {
        throw StateError('Expected input $expectedInput, got ${input.shape}.');
      }
      if (output.shape.length != 2 ||
          output.shape[0] != 1 ||
          output.shape[1] <= 0) {
        throw StateError('Expected output [1, classes], got ${output.shape}.');
      }
      stage = 'TensorDataTypeMismatch';
      if (input.type != TensorType.float32 && input.type != TensorType.uint8) {
        throw StateError('Unsupported model input type: ${input.type}.');
      }
      if (output.type != TensorType.float32 &&
          output.type != TensorType.uint8) {
        throw StateError('Unsupported model output type: ${output.type}.');
      }

      stage = 'LabelCountMismatch';
      final outputClasses = output.shape[1];
      if (labels.length != outputClasses) {
        throw StateError(
          'Label count ${labels.length} does not match the model output '
          'class count $outputClasses for ${modelType.name}.',
        );
      }

      return _LoadedHandwritingModel(
        interpreter: interpreter,
        modelSha256: modelSha256,
        labels: labels,
        inputShape: List<int>.unmodifiable(input.shape),
        inputWidth: input.shape[2],
        inputHeight: input.shape[1],
        inputType: input.type,
        inputQuantizationScale: input.params.scale,
        inputQuantizationZeroPoint: input.params.zeroPoint,
        outputShape: List<int>.unmodifiable(output.shape),
        outputClasses: outputClasses,
        outputType: output.type,
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[Handwriting] SelectedModelType=${modelType.name} '
            'ModelAssetPath=${modelType.modelAsset} '
            'LabelsAssetPath=${modelType.labelsAsset} '
            'ModelAssetLoaded=$modelAssetLoaded LabelsAssetLoaded=$labelsAssetLoaded '
            'InterpreterInitialized=${interpreter != null} '
            'InitializationError=$stage: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      interpreter?.close();
      throw const HandwritingClassifierException(
        'Handwriting recognition is unavailable right now.',
      );
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final model in _loadedModels.values) {
      model.interpreter.close();
    }
    _loadedModels.clear();
    // The owning _modelFor call closes a pending interpreter on completion.
  }
}

class _LoadedHandwritingModel {
  const _LoadedHandwritingModel({
    required this.interpreter,
    required this.modelSha256,
    required this.labels,
    required this.inputShape,
    required this.inputWidth,
    required this.inputHeight,
    required this.inputType,
    required this.inputQuantizationScale,
    required this.inputQuantizationZeroPoint,
    required this.outputShape,
    required this.outputClasses,
    required this.outputType,
  });

  final Interpreter interpreter;
  final String modelSha256;
  final List<String> labels;
  final List<int> inputShape;
  final int inputWidth;
  final int inputHeight;
  final TensorType inputType;
  final double inputQuantizationScale;
  final int inputQuantizationZeroPoint;
  final List<int> outputShape;
  final int outputClasses;
  final TensorType outputType;
}
