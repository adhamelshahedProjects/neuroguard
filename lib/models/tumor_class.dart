import 'package:flutter/material.dart';
import '../core/theme/clinical_theme.dart';

/// Exact verified output index mapping for `cls_out` (shape `[1, 4]`, float32).
///
/// - Index 0: `Glioma`
/// - Index 1: `Meningioma`
/// - Index 2: `Pituitary`
/// - Index 3: `No Tumor`
enum TumorClass {
  glioma(
    index: 0,
    label: 'Glioma',
    shortSummary: 'Intra-axial glial tissue abnormality pattern detected.',
    overlayR: 244,
    overlayG: 63,
    overlayB: 94,
    contourR: 255,
    contourG: 148,
    contourB: 168,
  ),
  meningioma(
    index: 1,
    label: 'Meningioma',
    shortSummary: 'Extra-axial meningeal region abnormality pattern detected.',
    overlayR: 245,
    overlayG: 158,
    overlayB: 11,
    contourR: 253,
    contourG: 224,
    contourB: 71,
  ),
  pituitary(
    index: 2,
    label: 'Pituitary',
    shortSummary: 'Sellar / pituitary region abnormality pattern detected.',
    overlayR: 249,
    overlayG: 115,
    overlayB: 22,
    contourR: 254,
    contourG: 196,
    contourB: 144,
  ),
  noTumor(
    index: 3,
    label: 'No Tumor',
    shortSummary: 'No focal tumor region detected on this MRI slice.',
    overlayR: 16,
    overlayG: 185,
    overlayB: 129,
    contourR: 110,
    contourG: 231,
    contourB: 183,
  );

  const TumorClass({
    required this.index,
    required this.label,
    required this.shortSummary,
    required this.overlayR,
    required this.overlayG,
    required this.overlayB,
    required this.contourR,
    required this.contourG,
    required this.contourB,
  });

  final int index;
  final String label;
  final String shortSummary;
  final int overlayR;
  final int overlayG;
  final int overlayB;
  final int contourR;
  final int contourG;
  final int contourB;

  bool get isTumor => this != TumorClass.noTumor;

  Color semanticColor(ClinicalColors colors) {
    switch (this) {
      case TumorClass.glioma:
        return colors.glioma;
      case TumorClass.meningioma:
        return colors.meningioma;
      case TumorClass.pituitary:
        return colors.pituitary;
      case TumorClass.noTumor:
        return colors.noTumor;
    }
  }

  /// High-contrast RGB color usable directly inside PDF reports & canvas cards.
  Color get overlayColor => Color.fromARGB(255, overlayR, overlayG, overlayB);

  Color get contourColor => Color.fromARGB(255, contourR, contourG, contourB);

  static TumorClass fromIndex(int index) {
    switch (index) {
      case 0:
        return TumorClass.glioma;
      case 1:
        return TumorClass.meningioma;
      case 2:
        return TumorClass.pituitary;
      case 3:
        return TumorClass.noTumor;
      default:
        throw RangeError.index(index, TumorClass.values, 'classIndex');
    }
  }
}

/// Ranked class probability entry returned for confidence bar breakdowns.
class ClassProbability {
  const ClassProbability({
    required this.tumorClass,
    required this.probability,
  });

  final TumorClass tumorClass;
  final double probability;

  double get percentage => (probability.clamp(0.0, 1.0)) * 100.0;
}
