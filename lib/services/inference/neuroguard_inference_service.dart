import 'dart:typed_data';

import 'neuroguard_inference_stub.dart'
    if (dart.library.io) 'neuroguard_inference_native.dart'
    if (dart.library.js_interop) 'neuroguard_inference_web.dart' as impl;

/// Raw float32 outputs returned by [NeuroGuardInferenceService.run].
class RawInferenceOutput {
  const RawInferenceOutput({
    required this.segProbabilities,
    required this.clsProbabilities,
    required this.latencyMs,
    required this.backendLabel,
  });

  /// Output index 0 (`seg_out`): flattened `[1, 256, 256, 1]` probability map (`65,536` floats).
  final Float32List segProbabilities;

  /// Output index 1 (`cls_out`): flattened `[1, 4]` class probabilities (`4` floats).
  final Float32List clsProbabilities;

  /// Pure interpreter execution duration in milliseconds.
  final int latencyMs;

  /// Active delegate / runtime description (e.g. `Android GPU`, `XNNPACK`, `WebAssembly`).
  final String backendLabel;
}

/// Platform-abstracted client-side TFLite inference contract.
///
/// - Mobile & Desktop: backed by `tflite_flutter` (`lib/services/inference/neuroguard_inference_native.dart`).
/// - Web: backed by `tflite_web` WASM runtime (`lib/services/inference/neuroguard_inference_web.dart`).
abstract class NeuroGuardInferenceService {
  bool get isInitialized;

  String get backendLabel;

  /// Loads `assets/models/neuroguard_unified.tflite` and validates its I/O shapes.
  Future<void> initialize();

  /// Executes unified segmentation and classification on a normalized `[1, 256, 256, 3]`
  /// float32 RGB buffer whose values lie in `[0.0, 1.0]`.
  Future<RawInferenceOutput> run(Float32List normalizedRgbInput);

  /// Releases native interpreter, hardware delegate, or runtime references.
  Future<void> dispose();
}

/// Instantiates the correct runtime implementation for the active target platform.
NeuroGuardInferenceService createNeuroGuardInferenceService() =>
    impl.createInferenceService();
