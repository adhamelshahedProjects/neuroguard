import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../core/constants/neuroguard_constants.dart';

/// Output of the deterministic NeuroGuard MRI preprocessing pipeline.
class PreprocessedScan {
  const PreprocessedScan({
    required this.inputTensor,
    required this.displayBytes,
    required this.originalWidth,
    required this.originalHeight,
    required this.historyImageBytes,
    required this.historyWidth,
    required this.historyHeight,
  });

  /// Flat float32 NHWC buffer of shape `[1, 256, 256, 3]`, RGB channel order,
  /// strictly normalized to `[0.0, 1.0]` via `pixel / 255.0`.
  final Float32List inputTensor;

  /// EXIF-normalized MRI image bytes for canvas rendering and PDF/PNG export.
  final Uint8List displayBytes;
  final int originalWidth;
  final int originalHeight;

  /// Compact JPEG snapshot for quota-safe persistence in `shared_preferences`.
  final Uint8List historyImageBytes;
  final int historyWidth;
  final int historyHeight;
}

/// Decodes and normalizes raw MRI image bytes to match `neuroguard_unified.tflite`.
///
/// Strict tensor contract:
/// - Input shape: `[1, 256, 256, 3]`
/// - Dtype: `float32`
/// - Color order: `RGB`
/// - Normalization: `pixel / 255.0` -> `[0.0, 1.0]` (never raw `[0, 255]` or `[-1, 1]`).
class ImagePreprocessingService {
  const ImagePreprocessingService();

  /// Runs image decoding, resizing, and tensor packing off the UI thread.
  Future<PreprocessedScan> preprocess(Uint8List rawBytes) {
    return compute(_preprocessWorker, rawBytes);
  }

  /// Synchronous pure-Dart helper for normalizing an already-decoded image.
  static Float32List imageToNormalizedRgbFloat32(img.Image source) {
    final resized = img.copyResize(
      source,
      width: NeuroGuardConstants.inputWidth,
      height: NeuroGuardConstants.inputHeight,
      interpolation: img.Interpolation.linear,
    );

    // Guarantee 3-channel 8-bit RGB layout even for grayscale or RGBA MRIs.
    final rgb = resized.convert(format: img.Format.uint8, numChannels: 3);
    final tensor = Float32List(NeuroGuardConstants.inputElementCount);

    int offset = 0;
    const double inv255 = 1.0 / NeuroGuardConstants.pixelNormalizationDivisor;
    for (int y = 0; y < NeuroGuardConstants.inputHeight; y++) {
      for (int x = 0; x < NeuroGuardConstants.inputWidth; x++) {
        final pixel = rgb.getPixel(x, y);
        tensor[offset++] = (pixel.r.toDouble() * inv255).clamp(0.0, 1.0);
        tensor[offset++] = (pixel.g.toDouble() * inv255).clamp(0.0, 1.0);
        tensor[offset++] = (pixel.b.toDouble() * inv255).clamp(0.0, 1.0);
      }
    }
    return tensor;
  }
}

PreprocessedScan _preprocessWorker(Uint8List rawBytes) {
  if (rawBytes.isEmpty) {
    throw const FormatException('The selected image file is empty.');
  }

  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) {
    throw const FormatException(
      'Unable to decode image. Please select a valid JPG or PNG MRI scan.',
    );
  }

  final exifOrientation = decoded.exif.imageIfd.orientation;
  final needsOrientationBake = exifOrientation != null && exifOrientation != 1;
  final oriented = needsOrientationBake ? img.bakeOrientation(decoded) : decoded;

  final inputTensor =
      ImagePreprocessingService.imageToNormalizedRgbFloat32(oriented);

  final displayBytes = needsOrientationBake
      ? Uint8List.fromList(img.encodePng(oriented))
      : rawBytes;

  // Prepare compact JPEG copy capped at 512px max edge for reliable local storage.
  final int maxDim = NeuroGuardConstants.historyThumbnailMaxDim;
  final img.Image historyImg;
  if (oriented.width > maxDim || oriented.height > maxDim) {
    if (oriented.width >= oriented.height) {
      historyImg = img.copyResize(
        oriented,
        width: maxDim,
        interpolation: img.Interpolation.linear,
      );
    } else {
      historyImg = img.copyResize(
        oriented,
        height: maxDim,
        interpolation: img.Interpolation.linear,
      );
    }
  } else {
    historyImg = oriented;
  }

  final historyRgb = historyImg.convert(format: img.Format.uint8, numChannels: 3);
  final historyBytes = Uint8List.fromList(img.encodeJpg(historyRgb, quality: 82));

  return PreprocessedScan(
    inputTensor: inputTensor,
    displayBytes: displayBytes,
    originalWidth: oriented.width,
    originalHeight: oriented.height,
    historyImageBytes: historyBytes,
    historyWidth: historyImg.width,
    historyHeight: historyImg.height,
  );
}
