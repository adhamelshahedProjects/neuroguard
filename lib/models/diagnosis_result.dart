import 'dart:typed_data';

import '../core/constants/neuroguard_constants.dart';
import 'bounding_box.dart';
import 'tumor_class.dart';

/// Full immutable output of a single NeuroGuard brain MRI analysis pass.
class DiagnosisResult {
  const DiagnosisResult({
    required this.id,
    required this.fileName,
    required this.analyzedAt,
    required this.displayImageBytes,
    required this.imageWidth,
    required this.imageHeight,
    required this.predictedClass,
    required this.probabilities,
    required this.activeMaskPixels,
    required this.relativeAreaPercent,
    required this.latencyMs,
    required this.backendLabel,
    required this.binaryMask,
    this.boundingBox,
    this.maskOverlayPngBytes,
  });

  final String id;
  final String fileName;
  final DateTime analyzedAt;

  /// Oriented source MRI bytes displayed inside the diagnostic canvas & reports.
  final Uint8List displayImageBytes;
  final int imageWidth;
  final int imageHeight;

  final TumorClass predictedClass;

  /// Raw 4-class probabilities ordered strictly by model index `[0, 1, 2, 3]`.
  final List<double> probabilities;

  final int activeMaskPixels;
  final double relativeAreaPercent;
  final int latencyMs;
  final String backendLabel;

  /// Length `256 * 256` (`0` = background, `1` = active tumor pixel after noise suppression).
  final Uint8List binaryMask;

  /// Null when `predictedClass == TumorClass.noTumor` or `activeMaskPixels == 0`.
  final TumorBoundingBox? boundingBox;

  /// Smooth `256 × 256` RGBA overlay PNG (null when no tumor region is active).
  final Uint8List? maskOverlayPngBytes;

  double get topConfidence => probabilities[predictedClass.index].clamp(0.0, 1.0);

  double get topConfidencePercent => topConfidence * 100.0;

  bool get hasDetectedRegion =>
      predictedClass.isTumor && activeMaskPixels > 0 && boundingBox != null;

  /// All 4 classes sorted descending by probability for ranked confidence bars.
  List<ClassProbability> get rankedProbabilities {
    final list = List<ClassProbability>.generate(
      NeuroGuardConstants.numClasses,
      (i) => ClassProbability(
        tumorClass: TumorClass.fromIndex(i),
        probability: i < probabilities.length ? probabilities[i] : 0.0,
      ),
    );
    list.sort((a, b) => b.probability.compareTo(a.probability));
    return list;
  }

  String get statusHeadline => hasDetectedRegion
      ? '${predictedClass.label} Region Segmented'
      : predictedClass.isTumor
          ? '${predictedClass.label} — ${NeuroGuardConstants.noTumorRegionLabel}'
          : NeuroGuardConstants.noTumorRegionLabel;
}
