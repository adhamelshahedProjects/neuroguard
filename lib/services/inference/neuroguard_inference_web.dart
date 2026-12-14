import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:web/web.dart' as web;

import '../../core/constants/neuroguard_constants.dart';
import 'neuroguard_inference_service.dart';

NeuroGuardInferenceService createInferenceService() =>
    WebNeuroGuardInferenceService();

@JS('__ngInitLiteRt')
external JSPromise<JSAny?> _jsInitLiteRt(JSUint8Array modelBytes);

@JS('__ngRunLiteRt')
external JSPromise<JSArray<JSFloat32Array>> _jsRunLiteRt(
  JSFloat32Array inputData,
  JSArray<JSNumber> shape,
);

/// Browser client-side implementation backed by Google AI Edge `LiteRT.js`
/// (`@litertjs/core` WebAssembly XNNPACK runtime).
class WebNeuroGuardInferenceService implements NeuroGuardInferenceService {
  static Future<void>? _bridgeInitFuture;

  bool _initialized = false;
  String _backendLabel = 'Uninitialized';

  @override
  bool get isInitialized => _initialized;

  @override
  String get backendLabel => _backendLabel;

  Future<void> _ensureJsBridgeLoaded() {
    if (_bridgeInitFuture != null) return _bridgeInitFuture!;

    final completer = Completer<void>();
    late final web.EventListener readyListener;
    readyListener = (web.Event _) {
      web.window.removeEventListener('ng-litert-ready', readyListener);
      if (!completer.isCompleted) {
        completer.complete();
      }
    }.toJS;

    web.window.addEventListener('ng-litert-ready', readyListener);

    final script =
        web.document.createElement('script') as web.HTMLScriptElement;
    script.type = 'module';
    script.textContent = '''
      import { loadLiteRt, loadAndCompile, Tensor } from 'https://cdn.jsdelivr.net/npm/@litertjs/core/+esm';

      let cachedModel = null;

      window.__ngInitLiteRt = async function(modelBytes) {
        if (cachedModel) return;
        await loadLiteRt('https://cdn.jsdelivr.net/npm/@litertjs/core/wasm/');
        cachedModel = await loadAndCompile(modelBytes, { accelerator: 'wasm' });
      };

      window.__ngRunLiteRt = async function(inputData, shape) {
        if (!cachedModel) {
          throw new Error('LiteRT.js model is not initialized.');
        }
        const inputTensor = new Tensor(inputData, Array.from(shape));
        let outputs;
        try {
          outputs = await cachedModel.run(inputTensor);
        } finally {
          inputTensor.delete();
        }
        const arrays = [];
        for (const outTensor of outputs) {
          try {
            const typed = await outTensor.data();
            arrays.push(new Float32Array(typed));
          } finally {
            outTensor.delete();
          }
        }
        return arrays;
      };

      window.dispatchEvent(new Event('ng-litert-ready'));
    ''';

    script.onerror = (web.Event _) {
      web.window.removeEventListener('ng-litert-ready', readyListener);
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('Failed to load LiteRT.js module from CDN.'),
        );
      }
    }.toJS;

    web.document.head?.appendChild(script);

    _bridgeInitFuture = completer.future.timeout(
      const Duration(seconds: 25),
      onTimeout: () {
        web.window.removeEventListener('ng-litert-ready', readyListener);
        throw StateError('Timed out while loading LiteRT.js WebAssembly runtime.');
      },
    );

    return _bridgeInitFuture!;
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      await _ensureJsBridgeLoaded();

      final byteData = await rootBundle.load(NeuroGuardConstants.modelAssetPath);
      final modelBytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      await _jsInitLiteRt(modelBytes.toJS).toDart;
      _initialized = true;
      _backendLabel = 'LiteRT.js WebAssembly';
    } catch (e) {
      _bridgeInitFuture = null;
      _initialized = false;
      throw StateError(
        'Failed to initialize LiteRT.js WebAssembly runtime. '
        'Verify internet access to jsDelivr CDN. Details: $e',
      );
    }
  }

  @override
  Future<RawInferenceOutput> run(Float32List normalizedRgbInput) async {
    if (!_initialized) {
      await initialize();
    }

    if (normalizedRgbInput.length != NeuroGuardConstants.inputElementCount) {
      throw ArgumentError.value(
        normalizedRgbInput.length,
        'normalizedRgbInput',
        'Must contain exactly ${NeuroGuardConstants.inputElementCount} float32 values ([1, 256, 256, 3]).',
      );
    }

    final jsShape =
        NeuroGuardConstants.inputShape.map((dim) => dim.toJS).toList().toJS;

    final stopwatch = Stopwatch()..start();
    final jsOutputs =
        await _jsRunLiteRt(normalizedRgbInput.toJS, jsShape).toDart;
    final outputArrays = jsOutputs.toDart.map((arr) => arr.toDart).toList();
    stopwatch.stop();

    Float32List? segList;
    Float32List? clsList;
    for (final arr in outputArrays) {
      if (arr.length == NeuroGuardConstants.totalMaskPixels) {
        segList = arr;
      } else if (arr.length == NeuroGuardConstants.numClasses) {
        clsList = arr;
      }
    }

    if (segList == null || clsList == null) {
      throw StateError(
        'Unexpected LiteRT.js output tensor sizes: '
        '${outputArrays.map((a) => a.length).toList()}.',
      );
    }

    return RawInferenceOutput(
      segProbabilities: segList,
      clsProbabilities: clsList,
      latencyMs: stopwatch.elapsedMilliseconds,
      backendLabel: _backendLabel,
    );
  }

  @override
  Future<void> dispose() async {
    _initialized = false;
    _backendLabel = 'Disposed';
  }
}
