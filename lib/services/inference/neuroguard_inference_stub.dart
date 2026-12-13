import 'dart:typed_data';

import 'neuroguard_inference_service.dart';

NeuroGuardInferenceService createInferenceService() =>
    _UnsupportedNeuroGuardInferenceService();

class _UnsupportedNeuroGuardInferenceService
    implements NeuroGuardInferenceService {
  @override
  bool get isInitialized => false;

  @override
  String get backendLabel => 'Unsupported';

  @override
  Future<void> initialize() async {
    throw UnsupportedError(
      'NeuroGuard TFLite inference is unsupported on this platform.',
    );
  }

  @override
  Future<RawInferenceOutput> run(Float32List normalizedRgbInput) async {
    throw UnsupportedError(
      'NeuroGuard TFLite inference is unsupported on this platform.',
    );
  }

  @override
  Future<void> dispose() async {}
}
