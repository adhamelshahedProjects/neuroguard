import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart';

import '../../core/constants/neuroguard_constants.dart';
import 'neuroguard_inference_service.dart';

NeuroGuardInferenceService createInferenceService() =>
    NativeNeuroGuardInferenceService();

/// Native Mobile & Desktop implementation backed by `tflite_flutter`
/// using pure `TFLITE_BUILTINS` (no Flex delegate dependency).
class NativeNeuroGuardInferenceService implements NeuroGuardInferenceService {
  Interpreter? _interpreter;
  Delegate? _activeDelegate;
  String _backendLabel = 'Uninitialized';

  @override
  bool get isInitialized => _interpreter != null;

  @override
  String get backendLabel => _backendLabel;

  @override
  Future<void> initialize() async {
    if (_interpreter != null) return;

    final int threads = math.max(2, math.min(4, Platform.numberOfProcessors));
    final attempts = <_DelegateCandidate>[];

    if (Platform.isAndroid) {
      attempts.add(
        _DelegateCandidate(
          label: 'Android GPU (v2)',
          build: () {
            final delegate = GpuDelegateV2();
            final options = InterpreterOptions()
              ..threads = threads
              ..addDelegate(delegate);
            return _ConfiguredOptions(options: options, delegate: delegate);
          },
        ),
      );
      attempts.add(_xnnpackCandidate('XNNPACK ($threads threads)', threads));
    } else if (Platform.isIOS) {
      attempts.add(
        _DelegateCandidate(
          label: 'iOS Metal GPU',
          build: () {
            final options = InterpreterOptions()
              ..threads = threads
              ..useMetalDelegateForIOS = true;
            return _ConfiguredOptions(options: options);
          },
        ),
      );
      attempts.add(_xnnpackCandidate('XNNPACK ($threads threads)', threads));
    } else {
      attempts.add(_xnnpackCandidate('XNNPACK ($threads threads)', threads));
    }

    // Final guaranteed standard CPU fallback.
    attempts.add(
      _DelegateCandidate(
        label: 'CPU ($threads threads)',
        build: () {
          final options = InterpreterOptions()..threads = threads;
          return _ConfiguredOptions(options: options);
        },
      ),
    );

    Object? lastError;
    for (final candidate in attempts) {
      Delegate? createdDelegate;
      InterpreterOptions? createdOptions;
      try {
        final configured = candidate.build();
        createdDelegate = configured.delegate;
        createdOptions = configured.options;

        final interpreter = await Interpreter.fromAsset(
          NeuroGuardConstants.modelAssetPath,
          options: createdOptions,
        );
        _validateTensorContract(interpreter);

        _interpreter = interpreter;
        _activeDelegate = createdDelegate;
        _backendLabel = candidate.label;
        return;
      } on ArgumentError catch (e) {
        createdDelegate?.delete();
        // Missing native libtensorflowlite_c binary on desktop is fatal across all delegates.
        if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
          throw StateError(
            'Unable to load the native TensorFlow Lite C library for '
            '${Platform.operatingSystem}. Place the compiled shared library '
            'inside the project blobs/ folder (see README.md "Desktop Native '
            'Runtime"). Original error: $e',
          );
        }
        lastError = e;
      } catch (e) {
        createdDelegate?.delete();
        lastError = e;
      }
    }

    throw StateError(
      'Failed to initialize NeuroGuard TFLite interpreter after trying all '
      'execution delegates. Last error: $lastError',
    );
  }

  _DelegateCandidate _xnnpackCandidate(String label, int threads) {
    return _DelegateCandidate(
      label: label,
      build: () {
        final delegate = XNNPackDelegate(
          options: XNNPackDelegateOptions(numThreads: threads),
        );
        final options = InterpreterOptions()
          ..threads = threads
          ..addDelegate(delegate);
        return _ConfiguredOptions(options: options, delegate: delegate);
      },
    );
  }

  void _validateTensorContract(Interpreter interpreter) {
    final inShape =
        interpreter.getInputTensor(NeuroGuardConstants.inputTensorIndex).shape;
    if (!_listEquals(inShape, NeuroGuardConstants.inputShape)) {
      interpreter.close();
      throw StateError(
        'Unexpected input[0] shape $inShape. '
        'Expected ${NeuroGuardConstants.inputShape}.',
      );
    }

    final segShape =
        interpreter.getOutputTensor(NeuroGuardConstants.segOutputIndex).shape;
    if (!_listEquals(segShape, NeuroGuardConstants.segOutputShape)) {
      interpreter.close();
      throw StateError(
        'Unexpected output[0] (seg_out) shape $segShape. '
        'Expected ${NeuroGuardConstants.segOutputShape}.',
      );
    }

    final clsShape =
        interpreter.getOutputTensor(NeuroGuardConstants.clsOutputIndex).shape;
    if (!_listEquals(clsShape, NeuroGuardConstants.clsOutputShape)) {
      interpreter.close();
      throw StateError(
        'Unexpected output[1] (cls_out) shape $clsShape. '
        'Expected ${NeuroGuardConstants.clsOutputShape}.',
      );
    }
  }

  @override
  Future<RawInferenceOutput> run(Float32List normalizedRgbInput) async {
    if (_interpreter == null) {
      await initialize();
    }
    final interpreter = _interpreter!;

    if (normalizedRgbInput.length != NeuroGuardConstants.inputElementCount) {
      throw ArgumentError.value(
        normalizedRgbInput.length,
        'normalizedRgbInput',
        'Must contain exactly ${NeuroGuardConstants.inputElementCount} float32 values ([1, 256, 256, 3]).',
      );
    }

    final segOutput = Float32List(NeuroGuardConstants.totalMaskPixels);
    final clsOutput = Float32List(NeuroGuardConstants.numClasses);

    final stopwatch = Stopwatch()..start();
    interpreter.runForMultipleInputs(
      <Object>[normalizedRgbInput.buffer],
      <int, Object>{
        NeuroGuardConstants.segOutputIndex: segOutput.buffer,
        NeuroGuardConstants.clsOutputIndex: clsOutput.buffer,
      },
    );
    stopwatch.stop();

    return RawInferenceOutput(
      segProbabilities: segOutput,
      clsProbabilities: clsOutput,
      latencyMs: stopwatch.elapsedMilliseconds,
      backendLabel: _backendLabel,
    );
  }

  @override
  Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
    _activeDelegate?.delete();
    _activeDelegate = null;
    _backendLabel = 'Disposed';
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

class _ConfiguredOptions {
  const _ConfiguredOptions({required this.options, this.delegate});

  final InterpreterOptions options;
  final Delegate? delegate;
}

class _DelegateCandidate {
  const _DelegateCandidate({required this.label, required this.build});

  final String label;
  final _ConfiguredOptions Function() build;
}
