import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/neuroguard_constants.dart';
import '../models/diagnosis_result.dart';
import '../models/scan_record.dart';
import '../services/export/report_export_service.dart';
import '../services/history/scan_history_service.dart';
import '../services/image_preprocessing_service.dart';
import '../services/inference/neuroguard_inference_service.dart';
import '../services/postprocessing_service.dart';

enum AppDestination { workspace, history, about }

enum ModelStatus { idle, loading, ready, error }

/// Central application controller holding inference lifecycle, active viewer
/// controls, theme mode, local scan history, and report exports.
class NeuroGuardController extends ChangeNotifier {
  NeuroGuardController({
    NeuroGuardInferenceService? inferenceService,
    ImagePreprocessingService? preprocessingService,
    PostprocessingService? postprocessingService,
    ScanHistoryService? historyService,
    ReportExportService? exportService,
  })  : _inferenceService =
            inferenceService ?? createNeuroGuardInferenceService(),
        _preprocessingService =
            preprocessingService ?? const ImagePreprocessingService(),
        _postprocessingService =
            postprocessingService ?? const PostprocessingService(),
        _historyService = historyService ?? const ScanHistoryService(),
        _exportService = exportService ?? const ReportExportService();

  final NeuroGuardInferenceService _inferenceService;
  final ImagePreprocessingService _preprocessingService;
  final PostprocessingService _postprocessingService;
  final ScanHistoryService _historyService;
  final ReportExportService _exportService;

  AppDestination _destination = AppDestination.workspace;
  ThemeMode _themeMode = ThemeMode.dark;
  ModelStatus _modelStatus = ModelStatus.idle;
  String? _modelError;

  DiagnosisResult? _activeResult;
  bool _isAnalyzing = false;
  String? _analysisError;
  bool _isExporting = false;

  bool _showOverlay = true;
  double _maskOpacity = NeuroGuardConstants.defaultMaskOpacity;
  bool _showBoundingBox = true;

  List<ScanRecord> _history = <ScanRecord>[];
  bool _isLoadingHistory = false;

  AppDestination get destination => _destination;
  ThemeMode get themeMode => _themeMode;
  ModelStatus get modelStatus => _modelStatus;
  String get backendLabel => _inferenceService.backendLabel;
  String? get modelError => _modelError;

  DiagnosisResult? get activeResult => _activeResult;
  bool get isAnalyzing => _isAnalyzing;
  String? get analysisError => _analysisError;
  bool get isExporting => _isExporting;

  bool get showOverlay => _showOverlay;
  double get maskOpacity => _maskOpacity;
  bool get showBoundingBox => _showBoundingBox;

  List<ScanRecord> get history => List<ScanRecord>.unmodifiable(_history);
  bool get isLoadingHistory => _isLoadingHistory;

  /// Restores user theme preference, loads saved scan history, and pre-warms
  /// the TFLite interpreter asynchronously.
  Future<void> bootstrap() async {
    await Future.wait<void>(<Future<void>>[
      _loadThemeMode(),
      loadHistory(),
    ]);
    await initializeModel();
  }

  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(NeuroGuardConstants.themeStorageKey);
      if (saved == 'light') {
        _themeMode = ThemeMode.light;
      } else if (saved == 'dark') {
        _themeMode = ThemeMode.dark;
      }
      notifyListeners();
    } catch (_) {
      // Fall back silently to dark clinical workstation mode.
    }
  }

  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        NeuroGuardConstants.themeStorageKey,
        _themeMode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Ignore storage persistence errors for UI toggle.
    }
  }

  void setDestination(AppDestination value) {
    if (_destination == value) return;
    _destination = value;
    notifyListeners();
  }

  Future<void> initializeModel() async {
    if (_modelStatus == ModelStatus.loading ||
        _modelStatus == ModelStatus.ready) {
      return;
    }
    _modelStatus = ModelStatus.loading;
    _modelError = null;
    notifyListeners();

    try {
      await _inferenceService.initialize();
      _modelStatus = ModelStatus.ready;
    } catch (e) {
      _modelStatus = ModelStatus.error;
      _modelError = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadHistory() async {
    _isLoadingHistory = true;
    notifyListeners();
    try {
      _history = await _historyService.loadRecords();
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  /// Preprocesses an MRI scan to `[1, 256, 256, 3]` RGB `[0.0, 1.0]`, runs
  /// TFLite segmentation + classification, post-processes the outputs, displays
  /// results in the workspace, and persists the snapshot to local history.
  Future<void> analyzeImageBytes(Uint8List rawBytes, String fileName) async {
    if (_isAnalyzing) return;

    _isAnalyzing = true;
    _analysisError = null;
    _destination = AppDestination.workspace;
    notifyListeners();

    // Yield a frame so the analyzing indicator paints cleanly before inference.
    await Future<void>.delayed(const Duration(milliseconds: 24));

    try {
      if (!_inferenceService.isInitialized) {
        await initializeModel();
        if (_modelStatus != ModelStatus.ready) {
          throw StateError(
            _modelError ?? 'Inference engine failed to initialize.',
          );
        }
      }

      final preprocessed = await _preprocessingService.preprocess(rawBytes);
      final rawOutput = await _inferenceService.run(preprocessed.inputTensor);

      final now = DateTime.now();
      final id = '${now.microsecondsSinceEpoch}_${fileName.hashCode.abs()}';

      final result = _postprocessingService.process(
        id: id,
        fileName: fileName,
        analyzedAt: now,
        displayImageBytes: preprocessed.displayBytes,
        imageWidth: preprocessed.originalWidth,
        imageHeight: preprocessed.originalHeight,
        segProbabilities: rawOutput.segProbabilities,
        clsProbabilities: rawOutput.clsProbabilities,
        latencyMs: rawOutput.latencyMs,
        backendLabel: rawOutput.backendLabel,
      );

      _activeResult = result;
      _showOverlay = true;
      _showBoundingBox = true;

      final record = ScanRecord.fromResult(
        result,
        compactImageBytes: preprocessed.historyImageBytes,
        storedWidth: preprocessed.historyWidth,
        storedHeight: preprocessed.historyHeight,
      );
      _history = await _historyService.saveRecord(record);
    } catch (e) {
      _analysisError = e.toString().replaceFirst(RegExp(r'^(StateError|FormatException|Bad state):\s*'), '');
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  void openHistoryRecord(ScanRecord record) {
    _analysisError = null;
    _activeResult = _postprocessingService.restoreFromRecord(record);
    _showOverlay = true;
    _showBoundingBox = true;
    _destination = AppDestination.workspace;
    notifyListeners();
  }

  Future<void> deleteHistoryRecord(String id) async {
    _history = await _historyService.deleteRecord(id);
    if (_activeResult?.id == id) {
      _activeResult = null;
    }
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _historyService.clearAll();
    _history = <ScanRecord>[];
    notifyListeners();
  }

  void clearActiveScan() {
    _activeResult = null;
    _analysisError = null;
    notifyListeners();
  }

  void setShowOverlay(bool value) {
    if (_showOverlay == value) return;
    _showOverlay = value;
    notifyListeners();
  }

  void setMaskOpacity(double value) {
    final clamped = value.clamp(0.0, 1.0);
    if ((_maskOpacity - clamped).abs() < 0.001) return;
    _maskOpacity = clamped;
    notifyListeners();
  }

  void setShowBoundingBox(bool value) {
    if (_showBoundingBox == value) return;
    _showBoundingBox = value;
    notifyListeners();
  }

  Future<String> exportPdf({ScanRecord? record}) async {
    final target = record != null
        ? _postprocessingService.restoreFromRecord(record)
        : _activeResult;
    if (target == null) {
      throw StateError('No analyzed MRI scan is selected to export.');
    }
    _isExporting = true;
    notifyListeners();
    try {
      return await _exportService.exportPdf(
        result: target,
        maskOpacity: _maskOpacity,
        showBoundingBox: _showBoundingBox,
      );
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  Future<String?> exportPng({ScanRecord? record}) async {
    final target = record != null
        ? _postprocessingService.restoreFromRecord(record)
        : _activeResult;
    if (target == null) {
      throw StateError('No analyzed MRI scan is selected to export.');
    }
    _isExporting = true;
    notifyListeners();
    try {
      return await _exportService.exportPng(
        result: target,
        maskOpacity: _maskOpacity,
        showBoundingBox: _showBoundingBox,
      );
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _inferenceService.dispose();
    super.dispose();
  }
}
