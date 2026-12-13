import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_web/tflite_web.dart';

import '../../core/constants/neuroguard_constants.dart';
import 'neuroguard_inference_service.dart';

NeuroGuardInferenceService createInferenceService() =>
    WebNeuroGuardInferenceService();

/// Browser client-side implementation backed by `tflite_web` (WebAssembly).
/// Runs the exact same `assets/models/neuroguard_unified.tflite` binary
/// without importing `dart:ffi`.
class WebNeuroGuardInferenceService implements NeuroGuardInferenceService {
  static Future<void>? _runtimeInitFuture;

  TFLiteModel? _model;
  String _backendLabel = 'Uninitialized';

  @override
  bool get isInitialized => _model != null;

  @override
  String get backendLabel => _backendLabel;

  @override
  Future<void> initialize() async {
    if (_model != null) return;

    try {
      _runtimeInitFuture ??= TFLiteWeb.initializeUsingCDN();
      await _runtimeInitFuture;
    } catch (e) {
      _runtimeInitFuture = null;
      throw StateError(
        'Failed to initialize the TFLite WebAssembly runtime from CDN. '
        'Verify internet access or configure self-hosted tfjs-tflite assets '
        '(see README.md). Details: $e',
      );
    }

    final byteData = await rootBundle.load(NeuroGuardConstants.modelAssetPath);
    final modelBytes = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );

    _model = await TFLiteModel.fromMemory(modelBytes);
    _backendLabel = 'WebAssembly (tflite_web)';
  }

  @override
  Future<RawInferenceOutput> run(Float32List normalizedRgbInput) async {
    if (_model == null) {
      await initialize();
    }
    final model = _model!;

    if (normalizedRgbInput.length != NeuroGuardConstants.inputElementCount) {
      throw ArgumentError.value(
        normalizedRgbInput.length,
        'normalizedRgbInput',
        'Must contain exactly ${NeuroGuardConstants.inputElementCount} float32 values ([1, 256, 256, 3]).',
      );
    }

    final inputTensor = Tensor(
      normalizedRgbInput,
      shape: NeuroGuardConstants.inputShape,
      type: TFLiteDataType.float32,
    );

    final stopwatch = Stopwatch()..start();
    final outputs = model.predict<NamedTensorMap>(inputTensor);
    final segTensor = _resolveOutputTensor(
      outputs,
      candidateNames: NeuroGuardConstants.segWebTensorNames,
      expectedSize: NeuroGuardConstants.totalMaskPixels,
      label: 'seg_out [1, 256, 256, 1]',
    );
    final clsTensor = _resolveOutputTensor(
      outputs,
      candidateNames: NeuroGuardConstants.clsWebTensorNames,
      expectedSize: NeuroGuardConstants.numClasses,
      label: 'cls_out [1, 4]',
    );

    final segList = segTensor.dataSync<List<double>>();
    final clsList = clsTensor.dataSync<List<double>>();
    stopwatch.stop();

    return RawInferenceOutput(
      segProbabilities: Float32List.fromList(segList),
      clsProbabilities: Float32List.fromList(clsList),
      latencyMs: stopwatch.elapsedMilliseconds,
      backendLabel: _backendLabel,
    );
  }

  Tensor _resolveOutputTensor(
    NamedTensorMap outputs, {
    required List<String> candidateNames,
    required int expectedSize,
    required String label,
  }) {
    for (final name in candidateNames) {
      try {
        final tensor = outputs[name];
        if (tensor.size == expectedSize) {
          return tensor;
        }
      } catch (_) {
        // Continue checking verified tensor/signature names.
      }
    }
    throw StateError(
      'Unable to locate output tensor $label in tflite_web NamedTensorMap. '
      'Tried keys: ${candidateNames.join(', ')}.',
    );
  }

  @override
  Future<void> dispose() async {
    _model = null;
    _backendLabel = 'Disposed';
  }
}
