import 'dart:convert';
import 'dart:typed_data';

import '../core/constants/neuroguard_constants.dart';
import 'bounding_box.dart';
import 'diagnosis_result.dart';
import 'tumor_class.dart';

/// Compact JSON-serializable snapshot persisted locally via `shared_preferences`.
///
/// The binary `256 × 256` mask is stored using compact run-length encoding (RLE)
/// so reopening any historical scan faithfully restores interactive overlay
/// opacity, tight bounding box geometry, and PDF/PNG report export without
/// exceeding browser `localStorage` quotas.
class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.fileName,
    required this.analyzedAt,
    required this.imageBase64,
    required this.imageWidth,
    required this.imageHeight,
    required this.predictedClassIndex,
    required this.probabilities,
    required this.activeMaskPixels,
    required this.relativeAreaPercent,
    required this.latencyMs,
    required this.backendLabel,
    required this.maskRle,
    this.boundingBox,
  });

  final String id;
  final String fileName;
  final DateTime analyzedAt;
  final String imageBase64;
  final int imageWidth;
  final int imageHeight;
  final int predictedClassIndex;
  final List<double> probabilities;
  final int activeMaskPixels;
  final double relativeAreaPercent;
  final int latencyMs;
  final String backendLabel;

  /// Run lengths alternating starting with background (`0`) pixel count.
  final List<int> maskRle;
  final TumorBoundingBox? boundingBox;

  TumorClass get predictedClass => TumorClass.fromIndex(predictedClassIndex);

  double get topConfidencePercent =>
      (probabilities[predictedClassIndex].clamp(0.0, 1.0)) * 100.0;

  bool get hasDetectedRegion =>
      predictedClass.isTumor && activeMaskPixels > 0 && boundingBox != null;

  Uint8List decodeImageBytes() => base64Decode(imageBase64);

  Uint8List decodeBinaryMask() => decodeMaskRle(
        maskRle,
        NeuroGuardConstants.totalMaskPixels,
      );

  static ScanRecord fromResult(
    DiagnosisResult result, {
    required Uint8List compactImageBytes,
    required int storedWidth,
    required int storedHeight,
  }) {
    return ScanRecord(
      id: result.id,
      fileName: result.fileName,
      analyzedAt: result.analyzedAt,
      imageBase64: base64Encode(compactImageBytes),
      imageWidth: storedWidth,
      imageHeight: storedHeight,
      predictedClassIndex: result.predictedClass.index,
      probabilities: List<double>.from(result.probabilities),
      activeMaskPixels: result.activeMaskPixels,
      relativeAreaPercent: result.relativeAreaPercent,
      latencyMs: result.latencyMs,
      backendLabel: result.backendLabel,
      maskRle: encodeMaskRle(result.binaryMask),
      boundingBox: result.boundingBox,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'fileName': fileName,
        'analyzedAt': analyzedAt.toIso8601String(),
        'imageBase64': imageBase64,
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
        'predictedClassIndex': predictedClassIndex,
        'probabilities': probabilities,
        'activeMaskPixels': activeMaskPixels,
        'relativeAreaPercent': relativeAreaPercent,
        'latencyMs': latencyMs,
        'backendLabel': backendLabel,
        'maskRle': maskRle,
        'boundingBox': boundingBox?.toJson(),
      };

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    final probs = (json['probabilities'] as List<dynamic>)
        .map((e) => (e as num).toDouble())
        .toList(growable: false);
    final rle = (json['maskRle'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => (e as num).toInt())
        .toList(growable: false);
    final rawBox = json['boundingBox'];
    return ScanRecord(
      id: json['id'] as String,
      fileName: json['fileName'] as String,
      analyzedAt: DateTime.parse(json['analyzedAt'] as String),
      imageBase64: json['imageBase64'] as String,
      imageWidth: (json['imageWidth'] as num).toInt(),
      imageHeight: (json['imageHeight'] as num).toInt(),
      predictedClassIndex: (json['predictedClassIndex'] as num).toInt(),
      probabilities: probs,
      activeMaskPixels: (json['activeMaskPixels'] as num).toInt(),
      relativeAreaPercent: (json['relativeAreaPercent'] as num).toDouble(),
      latencyMs: (json['latencyMs'] as num).toInt(),
      backendLabel: json['backendLabel'] as String? ?? 'TFLite',
      maskRle: rle,
      boundingBox: rawBox is Map<String, dynamic>
          ? TumorBoundingBox.fromJson(rawBox)
          : null,
    );
  }

  static List<int> encodeMaskRle(Uint8List mask) {
    if (mask.isEmpty) return const <int>[];
    final runs = <int>[];
    int currentVal = 0;
    int runLen = 0;
    for (int i = 0; i < mask.length; i++) {
      final v = mask[i] > 0 ? 1 : 0;
      if (v == currentVal) {
        runLen++;
      } else {
        runs.add(runLen);
        currentVal = v;
        runLen = 1;
      }
    }
    runs.add(runLen);
    return runs;
  }

  static Uint8List decodeMaskRle(List<int> runs, int totalLength) {
    final mask = Uint8List(totalLength);
    int offset = 0;
    int currentVal = 0;
    for (final len in runs) {
      if (len <= 0) {
        currentVal = 1 - currentVal;
        continue;
      }
      final end = (offset + len).clamp(0, totalLength);
      if (currentVal == 1) {
        mask.fillRange(offset, end, 1);
      }
      offset = end;
      currentVal = 1 - currentVal;
      if (offset >= totalLength) break;
    }
    return mask;
  }
}
