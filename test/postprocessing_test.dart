import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:neuroguard/core/constants/neuroguard_constants.dart';
import 'package:neuroguard/models/bounding_box.dart';
import 'package:neuroguard/models/scan_record.dart';
import 'package:neuroguard/models/tumor_class.dart';
import 'package:neuroguard/services/image_preprocessing_service.dart';
import 'package:neuroguard/services/postprocessing_service.dart';

void main() {
  const postprocessor = PostprocessingService();
  final dummyImageBytes = Uint8List.fromList(<int>[0, 1, 2, 3]);

  group('TumorClass index contract', () {
    test('matches exact verified cls_out mapping', () {
      expect(TumorClass.fromIndex(0), TumorClass.glioma);
      expect(TumorClass.fromIndex(0).label, 'Glioma');
      expect(TumorClass.fromIndex(1), TumorClass.meningioma);
      expect(TumorClass.fromIndex(1).label, 'Meningioma');
      expect(TumorClass.fromIndex(2), TumorClass.pituitary);
      expect(TumorClass.fromIndex(2).label, 'Pituitary');
      expect(TumorClass.fromIndex(3), TumorClass.noTumor);
      expect(TumorClass.fromIndex(3).label, 'No Tumor');
    });
  });

  group('ImagePreprocessingService normalization contract', () {
    test('normalizes RGB pixels strictly to [0.0, 1.0] via pixel / 255.0', () {
      final image = img.Image(width: 256, height: 256, numChannels: 3);
      for (int y = 0; y < 256; y++) {
        for (int x = 0; x < 256; x++) {
          image.setPixelRgb(x, y, 0, 128, 255);
        }
      }
      final tensor =
          ImagePreprocessingService.imageToNormalizedRgbFloat32(image);
      expect(tensor.length, NeuroGuardConstants.inputElementCount);
      expect(tensor[0], closeTo(0.0, 1e-6));
      expect(tensor[1], closeTo(128.0 / 255.0, 1e-5));
      expect(tensor[2], closeTo(1.0, 1e-6));
    });

    test('expands single-channel grayscale MRI to 3 RGB channels', () {
      final gray = img.Image(width: 64, height: 64, numChannels: 1);
      for (int y = 0; y < 64; y++) {
        for (int x = 0; x < 64; x++) {
          gray.setPixelR(x, y, 204);
        }
      }
      final tensor = ImagePreprocessingService.imageToNormalizedRgbFloat32(gray);
      expect(tensor.length, 256 * 256 * 3);
      expect(tensor[0], closeTo(204.0 / 255.0, 1e-5));
      expect(tensor[1], closeTo(204.0 / 255.0, 1e-5));
      expect(tensor[2], closeTo(204.0 / 255.0, 1e-5));
    });
  });

  group('PostprocessingService clinical rules', () {
    test('applies strict > 0.5 threshold, computes tight bbox and area %', () {
      final seg = Float32List(NeuroGuardConstants.totalMaskPixels);
      // Exactly 0.5 must NOT be included (strict > 0.5).
      seg[5 * 256 + 5] = 0.5;
      // 10 x 20 rectangle spanning x: [20..29], y: [30..49] -> 200 active pixels.
      for (int y = 30; y < 50; y++) {
        for (int x = 20; x < 30; x++) {
          seg[y * 256 + x] = 0.85;
        }
      }
      final cls = Float32List.fromList(<double>[0.12, 0.78, 0.06, 0.04]);

      final result = postprocessor.process(
        id: 't1',
        fileName: 'slice.png',
        analyzedAt: DateTime.utc(2026, 12, 13, 12, 0),
        displayImageBytes: dummyImageBytes,
        imageWidth: 512,
        imageHeight: 512,
        segProbabilities: seg,
        clsProbabilities: cls,
        latencyMs: 42,
        backendLabel: 'Test',
      );

      expect(result.predictedClass, TumorClass.meningioma);
      expect(result.hasDetectedRegion, isTrue);
      expect(result.activeMaskPixels, 200);
      expect(result.relativeAreaPercent, closeTo((200 / 65536) * 100, 1e-6));
      expect(
        result.boundingBox,
        const TumorBoundingBox(minX: 20, minY: 30, maxX: 29, maxY: 49),
      );
      expect(result.maskOverlayPngBytes, isNotNull);
      expect(result.rankedProbabilities.first.tumorClass, TumorClass.meningioma);
      expect(result.rankedProbabilities.last.tumorClass, TumorClass.noTumor);
    });

    test('suppresses stray segmentation noise when predicted class is No Tumor', () {
      final seg = Float32List(NeuroGuardConstants.totalMaskPixels);
      seg[100 * 256 + 100] = 0.99;
      seg[100 * 256 + 101] = 0.95;
      final cls = Float32List.fromList(<double>[0.02, 0.01, 0.03, 0.94]);

      final result = postprocessor.process(
        id: 't2',
        fileName: 'healthy.png',
        analyzedAt: DateTime.utc(2026, 12, 13, 12, 5),
        displayImageBytes: dummyImageBytes,
        imageWidth: 256,
        imageHeight: 256,
        segProbabilities: seg,
        clsProbabilities: cls,
        latencyMs: 31,
        backendLabel: 'Test',
      );

      expect(result.predictedClass, TumorClass.noTumor);
      expect(result.hasDetectedRegion, isFalse);
      expect(result.activeMaskPixels, 0);
      expect(result.relativeAreaPercent, 0.0);
      expect(result.boundingBox, isNull);
      expect(result.maskOverlayPngBytes, isNull);
      expect(result.statusHeadline, NeuroGuardConstants.noTumorRegionLabel);
    });

    test('returns 0.00% area and null bbox when tumor prediction has zero active pixels', () {
      final seg = Float32List(NeuroGuardConstants.totalMaskPixels);
      final cls = Float32List.fromList(<double>[0.61, 0.15, 0.14, 0.10]);

      final result = postprocessor.process(
        id: 't3',
        fileName: 'empty_mask.png',
        analyzedAt: DateTime.utc(2026, 12, 13, 12, 10),
        displayImageBytes: dummyImageBytes,
        imageWidth: 256,
        imageHeight: 256,
        segProbabilities: seg,
        clsProbabilities: cls,
        latencyMs: 28,
        backendLabel: 'Test',
      );

      expect(result.predictedClass, TumorClass.glioma);
      expect(result.hasDetectedRegion, isFalse);
      expect(result.activeMaskPixels, 0);
      expect(result.relativeAreaPercent, 0.0);
      expect(result.boundingBox, isNull);
      expect(result.maskOverlayPngBytes, isNull);
    });

    test('round-trips binary segmentation mask accurately through RLE', () {
      final original = Uint8List(NeuroGuardConstants.totalMaskPixels);
      original[0] = 1;
      for (int i = 1024; i < 1500; i++) {
        original[i] = 1;
      }
      original[original.length - 1] = 1;

      final encoded = ScanRecord.encodeMaskRle(original);
      final decoded = ScanRecord.decodeMaskRle(encoded, original.length);
      expect(decoded, orderedEquals(original));
    });
  });
}
