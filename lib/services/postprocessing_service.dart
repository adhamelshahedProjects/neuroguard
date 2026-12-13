import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../core/constants/neuroguard_constants.dart';
import '../models/bounding_box.dart';
import '../models/diagnosis_result.dart';
import '../models/scan_record.dart';
import '../models/tumor_class.dart';

/// Pure-Dart clinical post-processing for `seg_out` (`[1, 256, 256, 1]`) and
/// `cls_out` (`[1, 4]`).
class PostprocessingService {
  const PostprocessingService();

  /// Builds a complete [DiagnosisResult] from raw model float32 outputs.
  ///
  /// Rules enforced:
  /// 1. `predictedClass = argmax(clsProbabilities)` mapped via [TumorClass.fromIndex].
  /// 2. Binary mask computed strictly using `segProbabilities[i] > 0.5`.
  /// 3. If `predictedClass == TumorClass.noTumor` or active pixel count is `0`,
  ///    stray mask noise is completely suppressed (`0` pixels, `0.00%` area, null bbox).
  /// 4. Tight inclusive bounding box `(minX, minY, maxX, maxY)` computed across
  ///    active mask pixels.
  /// 5. `relativeAreaPercent = (activePixels / (256 * 256)) * 100.0`.
  DiagnosisResult process({
    required String id,
    required String fileName,
    required DateTime analyzedAt,
    required Uint8List displayImageBytes,
    required int imageWidth,
    required int imageHeight,
    required Float32List segProbabilities,
    required Float32List clsProbabilities,
    required int latencyMs,
    required String backendLabel,
  }) {
    if (clsProbabilities.length != NeuroGuardConstants.numClasses) {
      throw StateError(
        'Expected ${NeuroGuardConstants.numClasses} classification scores '
        'from cls_out, got ${clsProbabilities.length}.',
      );
    }
    if (segProbabilities.length != NeuroGuardConstants.totalMaskPixels) {
      throw StateError(
        'Expected ${NeuroGuardConstants.totalMaskPixels} segmentation values '
        'from seg_out, got ${segProbabilities.length}.',
      );
    }

    final sanitizedProbs = List<double>.generate(
      NeuroGuardConstants.numClasses,
      (i) {
        final v = clsProbabilities[i];
        if (v.isNaN || v.isInfinite) return 0.0;
        return v.clamp(0.0, 1.0);
      },
      growable: false,
    );

    int topIndex = 0;
    double topScore = sanitizedProbs[0];
    for (int i = 1; i < sanitizedProbs.length; i++) {
      if (sanitizedProbs[i] > topScore) {
        topScore = sanitizedProbs[i];
        topIndex = i;
      }
    }
    final predictedClass = TumorClass.fromIndex(topIndex);

    final binaryMask = Uint8List(NeuroGuardConstants.totalMaskPixels);
    int activePixels = 0;
    int minX = NeuroGuardConstants.inputWidth;
    int minY = NeuroGuardConstants.inputHeight;
    int maxX = -1;
    int maxY = -1;

    if (predictedClass.isTumor) {
      const int w = NeuroGuardConstants.inputWidth;
      const int h = NeuroGuardConstants.inputHeight;
      const double threshold = NeuroGuardConstants.maskThreshold;

      for (int y = 0; y < h; y++) {
        final rowOffset = y * w;
        for (int x = 0; x < w; x++) {
          final prob = segProbabilities[rowOffset + x];
          if (!prob.isNaN && prob > threshold) {
            binaryMask[rowOffset + x] = 1;
            activePixels++;
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        }
      }
    }

    // Suppress any empty / No Tumor region outputs explicitly.
    if (!predictedClass.isTumor || activePixels == 0) {
      return DiagnosisResult(
        id: id,
        fileName: fileName,
        analyzedAt: analyzedAt,
        displayImageBytes: displayImageBytes,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        predictedClass: predictedClass,
        probabilities: sanitizedProbs,
        activeMaskPixels: 0,
        relativeAreaPercent: 0.0,
        latencyMs: latencyMs,
        backendLabel: backendLabel,
        binaryMask: Uint8List(NeuroGuardConstants.totalMaskPixels),
        boundingBox: null,
        maskOverlayPngBytes: null,
      );
    }

    final boundingBox = TumorBoundingBox(
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
    );
    final relativeAreaPercent =
        (activePixels / NeuroGuardConstants.totalMaskPixels) * 100.0;
    final overlayBytes = renderMaskOverlayPng(binaryMask, predictedClass);

    return DiagnosisResult(
      id: id,
      fileName: fileName,
      analyzedAt: analyzedAt,
      displayImageBytes: displayImageBytes,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      predictedClass: predictedClass,
      probabilities: sanitizedProbs,
      activeMaskPixels: activePixels,
      relativeAreaPercent: relativeAreaPercent,
      latencyMs: latencyMs,
      backendLabel: backendLabel,
      binaryMask: binaryMask,
      boundingBox: boundingBox,
      maskOverlayPngBytes: overlayBytes,
    );
  }

  /// Rehydrates an interactive [DiagnosisResult] from a persisted [ScanRecord].
  DiagnosisResult restoreFromRecord(ScanRecord record) {
    final imageBytes = record.decodeImageBytes();
    final binaryMask = record.decodeBinaryMask();
    final predictedClass = record.predictedClass;
    final hasRegion =
        predictedClass.isTumor && record.activeMaskPixels > 0 && record.boundingBox != null;

    return DiagnosisResult(
      id: record.id,
      fileName: record.fileName,
      analyzedAt: record.analyzedAt,
      displayImageBytes: imageBytes,
      imageWidth: record.imageWidth,
      imageHeight: record.imageHeight,
      predictedClass: predictedClass,
      probabilities: record.probabilities,
      activeMaskPixels: hasRegion ? record.activeMaskPixels : 0,
      relativeAreaPercent: hasRegion ? record.relativeAreaPercent : 0.0,
      latencyMs: record.latencyMs,
      backendLabel: record.backendLabel,
      binaryMask: hasRegion
          ? binaryMask
          : Uint8List(NeuroGuardConstants.totalMaskPixels),
      boundingBox: hasRegion ? record.boundingBox : null,
      maskOverlayPngBytes:
          hasRegion ? renderMaskOverlayPng(binaryMask, predictedClass) : null,
    );
  }

  /// Generates a crisp `256 × 256` RGBA PNG mask with interior fill and a 1-px
  /// highlighted rim contour for clear anatomical boundary separation.
  static Uint8List renderMaskOverlayPng(
    Uint8List binaryMask,
    TumorClass tumorClass,
  ) {
    const int w = NeuroGuardConstants.inputWidth;
    const int h = NeuroGuardConstants.inputHeight;
    final overlay = img.Image(width: w, height: h, numChannels: 4);

    final int fr = tumorClass.overlayR;
    final int fg = tumorClass.overlayG;
    final int fb = tumorClass.overlayB;
    final int cr = tumorClass.contourR;
    final int cg = tumorClass.contourG;
    final int cb = tumorClass.contourB;

    for (int y = 0; y < h; y++) {
      final row = y * w;
      for (int x = 0; x < w; x++) {
        if (binaryMask[row + x] == 0) continue;

        final isEdge = x == 0 ||
            x == w - 1 ||
            y == 0 ||
            y == h - 1 ||
            binaryMask[row + x - 1] == 0 ||
            binaryMask[row + x + 1] == 0 ||
            binaryMask[row - w + x] == 0 ||
            binaryMask[row + w + x] == 0;

        if (isEdge) {
          overlay.setPixelRgba(x, y, cr, cg, cb, 255);
        } else {
          overlay.setPixelRgba(x, y, fr, fg, fb, 200);
        }
      }
    }

    return Uint8List.fromList(img.encodePng(overlay));
  }

  /// Renders a blended square/aspect-preserving RGB PNG pairing the MRI scan
  /// with the active segmentation overlay and optional tight bounding box for
  /// static PDF and PNG clinical report exports.
  static Uint8List renderCompositePreviewPng({
    required Uint8List sourceImageBytes,
    required Uint8List binaryMask,
    required TumorClass predictedClass,
    required bool showOverlay,
    required double maskOpacity,
    required bool showBoundingBox,
    TumorBoundingBox? boundingBox,
    int maxEdge = 640,
  }) {
    final decoded = img.decodeImage(sourceImageBytes);
    if (decoded == null) return sourceImageBytes;

    img.Image base;
    if (decoded.width > maxEdge || decoded.height > maxEdge) {
      base = decoded.width >= decoded.height
          ? img.copyResize(decoded, width: maxEdge, interpolation: img.Interpolation.linear)
          : img.copyResize(decoded, height: maxEdge, interpolation: img.Interpolation.linear);
    } else {
      base = decoded.clone();
    }
    base = base.convert(format: img.Format.uint8, numChannels: 3);

    final int bw = base.width;
    final int bh = base.height;

    if (showOverlay && predictedClass.isTumor && maskOpacity > 0.0) {
      final maskPng = renderMaskOverlayPng(binaryMask, predictedClass);
      final maskImg = img.decodePng(maskPng);
      if (maskImg != null) {
        final scaledMask = img.copyResize(
          maskImg,
          width: bw,
          height: bh,
          interpolation: img.Interpolation.linear,
        );
        final double clampedOpacity = maskOpacity.clamp(0.0, 1.0);
        for (int y = 0; y < bh; y++) {
          for (int x = 0; x < bw; x++) {
            final mp = scaledMask.getPixel(x, y);
            final double a = (mp.a.toDouble() / 255.0) * clampedOpacity;
            if (a <= 0.004) continue;
            final bp = base.getPixel(x, y);
            final int r = (bp.r * (1.0 - a) + mp.r * a).round().clamp(0, 255);
            final int g = (bp.g * (1.0 - a) + mp.g * a).round().clamp(0, 255);
            final int b = (bp.b * (1.0 - a) + mp.b * a).round().clamp(0, 255);
            base.setPixelRgb(x, y, r, g, b);
          }
        }
      }
    }

    if (showBoundingBox && predictedClass.isTumor && boundingBox != null) {
      final int x1 = (boundingBox.leftNorm * bw).round().clamp(0, bw - 1);
      final int y1 = (boundingBox.topNorm * bh).round().clamp(0, bh - 1);
      final int x2 = (boundingBox.rightNorm * bw).round().clamp(0, bw - 1);
      final int y2 = (boundingBox.bottomNorm * bh).round().clamp(0, bh - 1);
      final color = img.ColorRgb8(
        predictedClass.contourR,
        predictedClass.contourG,
        predictedClass.contourB,
      );
      img.drawRect(base, x1: x1, y1: y1, x2: x2, y2: y2, color: color, thickness: 2);
    }

    return Uint8List.fromList(img.encodePng(base));
  }
}
