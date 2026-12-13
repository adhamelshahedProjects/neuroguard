import '../core/constants/neuroguard_constants.dart';

/// Tight inclusive pixel bounding box in the `256 × 256` segmentation mask space.
class TumorBoundingBox {
  const TumorBoundingBox({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });

  final int minX;
  final int minY;
  final int maxX;
  final int maxY;

  int get width => (maxX - minX) + 1;
  int get height => (maxY - minY) + 1;

  // Normalized [0.0, 1.0] edges aligned cleanly over arbitrary MRI dimensions.
  double get leftNorm => minX / NeuroGuardConstants.inputWidth;
  double get topNorm => minY / NeuroGuardConstants.inputHeight;
  double get rightNorm => (maxX + 1) / NeuroGuardConstants.inputWidth;
  double get bottomNorm => (maxY + 1) / NeuroGuardConstants.inputHeight;

  String get coordinatesLabel => '($minX, $minY) → ($maxX, $maxY)';
  String get sizeLabel => '$width × $height px';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'minX': minX,
        'minY': minY,
        'maxX': maxX,
        'maxY': maxY,
      };

  factory TumorBoundingBox.fromJson(Map<String, dynamic> json) {
    return TumorBoundingBox(
      minX: (json['minX'] as num).toInt(),
      minY: (json['minY'] as num).toInt(),
      maxX: (json['maxX'] as num).toInt(),
      maxY: (json['maxY'] as num).toInt(),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TumorBoundingBox &&
            minX == other.minX &&
            minY == other.minY &&
            maxX == other.maxX &&
            maxY == other.maxY;
  }

  @override
  int get hashCode => Object.hash(minX, minY, maxX, maxY);

  @override
  String toString() => 'TumorBoundingBox($coordinatesLabel, $sizeLabel)';
}
