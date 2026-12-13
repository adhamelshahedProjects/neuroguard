/// Verified asset paths, TFLite tensor contract, and clinical constants
/// for the NeuroGuard unified brain MRI segmentation & classification model.
class NeuroGuardConstants {
  const NeuroGuardConstants._();

  static const String appName = 'NeuroGuard';
  static const String appTagline = 'Clinical Brain MRI Decision Support';
  static const String appVersion = '1.0.0';

  // Assets registered in pubspec.yaml
  static const String modelAssetPath = 'assets/models/neuroguard_unified.tflite';
  static const String logoAssetPath = 'assets/images/logo.png';
  static const String logoTransparentAssetPath =
      'assets/images/logo_transparent.png';
  static const String logoMarkAssetPath = 'assets/images/logo_mark.png';

  // Verified input tensor specification (Index 0: serving_default_scan_input:0)
  static const int inputTensorIndex = 0;
  static const int inputWidth = 256;
  static const int inputHeight = 256;
  static const int inputChannels = 3;
  static const List<int> inputShape = <int>[
    1,
    inputHeight,
    inputWidth,
    inputChannels,
  ];
  static const int inputElementCount = inputHeight * inputWidth * inputChannels;
  static const int totalMaskPixels = inputHeight * inputWidth; // 65,536
  static const double pixelNormalizationDivisor = 255.0;

  // Verified output tensor 0: seg_out (StatefulPartitionedCall_1:1)
  static const int segOutputIndex = 0;
  static const List<int> segOutputShape = <int>[1, inputHeight, inputWidth, 1];
  static const List<String> segWebTensorNames = <String>[
    'StatefulPartitionedCall_1:1',
    'seg_out',
    'Identity:1',
    'Identity',
  ];

  // Verified output tensor 1: cls_out (StatefulPartitionedCall_1:0)
  static const int clsOutputIndex = 1;
  static const int numClasses = 4;
  static const List<int> clsOutputShape = <int>[1, numClasses];
  static const List<String> clsWebTensorNames = <String>[
    'StatefulPartitionedCall_1:0',
    'cls_out',
    'Identity:0',
    'Identity_1',
  ];

  // Exact segmentation binarization threshold (strict greater-than 0.5)
  static const double maskThreshold = 0.5;
  static const double defaultMaskOpacity = 0.48;

  // Verified pure TFLITE_BUILTINS operator set from neuroguard_unified.tflite
  static const int modelTensorCount = 270;
  static const int modelOpCount = 138;
  static const String modelFileSizeLabel = '33.0 MiB';
  static const List<String> builtinOperators = <String>[
    'ADD',
    'CONCATENATION',
    'CONV_2D',
    'FULLY_CONNECTED',
    'LOGISTIC',
    'LOGICAL_OR',
    'MAX_POOL_2D',
    'MEAN',
    'MUL',
    'PACK',
    'SHAPE',
    'SOFTMAX',
    'STRIDED_SLICE',
    'TRANSPOSE_CONV',
  ];

  // Local storage preferences keys
  static const String historyStorageKey = 'neuroguard_scan_history_v1';
  static const String themeStorageKey = 'neuroguard_theme_mode_v1';
  static const int maxSavedScans = 20;
  static const int historyThumbnailMaxDim = 512;

  // Allowed upload image file extensions
  static const List<String> supportedExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
  ];

  // Mandatory clinical disclaimer text
  static const String medicalDisclaimer =
      'NeuroGuard is an AI research and clinical decision-support prototype. '
      'Results must be verified by a qualified radiologist or physician.';

  static const String noTumorRegionLabel = 'No Tumor Region Detected';

  // Responsive layout breakpoints (logical pixels)
  static const double compactBreakpoint = 640;
  static const double desktopBreakpoint = 960;
  static const double wideWorkstationBreakpoint = 1220;
}
