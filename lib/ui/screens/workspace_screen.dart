import 'dart:ui' show FontFeature;

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../core/utils/date_formatters.dart';
import '../../core/utils/platform_capabilities.dart';
import '../../models/diagnosis_result.dart';
import '../../models/scan_record.dart';
import '../../state/neuroguard_controller.dart';
import '../widgets/clinical_card.dart';
import '../widgets/diagnosis_badge_card.dart';
import '../widgets/diagnostic_viewer.dart';
import '../widgets/metrics_card.dart';
import '../widgets/mri_upload_zone.dart';
import '../widgets/probability_bars_card.dart';

/// Primary workstation screen hosting MRI upload, interactive mask inspection,
/// diagnostic metrics, export controls, and quick access to recent scans.
class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({super.key, required this.controller});

  final NeuroGuardController controller;

  Future<void> _exportPdf(BuildContext context) async {
    try {
      final fileName = await controller.exportPdf();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('PDF report ready: $fileName')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
    }
  }

  Future<void> _exportPng(BuildContext context) async {
    try {
      final saved = await controller.exportPng();
      if (!context.mounted || saved == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('PNG summary exported: $saved')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('PNG export failed: $e')));
    }
  }

  Future<void> _onFileSelected(Uint8List bytes, String fileName) {
    return controller.analyzeImageBytes(bytes, fileName);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final result = controller.activeResult;
    final screenW = MediaQuery.sizeOf(context).width;
    final isCompact = screenW < NeuroGuardConstants.compactBreakpoint;
    final pagePad = isCompact ? 16.0 : 24.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(pagePad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Header action bar
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Scan Workspace',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        result != null
                            ? 'Inspect segmentation mask alignment, confidence breakdown, and exportable metrics.'
                            : 'Upload a brain MRI image for unified 4-class tumor screening and region segmentation.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 13.5,
                            ),
                      ),
                    ],
                  ),
                  if (result != null)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: controller.isAnalyzing
                              ? null
                              : () => MriPickerActions.pickFromFiles(
                                    context,
                                    _onFileSelected,
                                  ),
                          icon: const Icon(Icons.upload_file_outlined, size: 17),
                          label: const Text('New Scan'),
                        ),
                        if (PlatformCapabilities.supportsCameraCapture)
                          IconButton.outlined(
                            tooltip: 'Capture with camera',
                            onPressed: controller.isAnalyzing
                                ? null
                                : () => MriPickerActions.pickFromCamera(
                                      context,
                                      _onFileSelected,
                                    ),
                            icon: const Icon(Icons.photo_camera_outlined, size: 19),
                          ),
                        _ExportReportMenuButton(
                          isExporting: controller.isExporting,
                          onExportPdf: () => _exportPdf(context),
                          onExportPng: () => _exportPng(context),
                        ),
                        IconButton.outlined(
                          tooltip: 'Close current scan',
                          onPressed: controller.isAnalyzing
                              ? null
                              : controller.clearActiveScan,
                          icon: const Icon(Icons.close, size: 19),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Model load diagnostic banner if initialization failed
              if (controller.modelStatus == ModelStatus.error &&
                  controller.modelError != null) ...<Widget>[
                _ErrorAlertBanner(
                  title: 'Inference Engine Unavailable',
                  message: controller.modelError!,
                  actionLabel: 'Retry Init',
                  onAction: controller.initializeModel,
                ),
                const SizedBox(height: 16),
              ],

              // Per-scan decode / inference error banner
              if (controller.analysisError != null) ...<Widget>[
                _ErrorAlertBanner(
                  title: 'Analysis Could Not Complete',
                  message: controller.analysisError!,
                ),
                const SizedBox(height: 16),
              ],

              // Primary body: analyzing progress / active diagnostic view / upload drop zone
              if (controller.isAnalyzing)
                _AnalyzingStateCard(backendLabel: controller.backendLabel)
              else if (result != null)
                _ActiveWorkstationBody(
                  result: result,
                  controller: controller,
                  onDropNewScan: _onFileSelected,
                  onExportPdf: () => _exportPdf(context),
                  onExportPng: () => _exportPng(context),
                )
              else ...<Widget>[
                MriUploadZone(
                  onFileSelected: _onFileSelected,
                  isBusy: controller.isAnalyzing,
                ),
                const SizedBox(height: 18),
                _PipelineOverviewStrip(colors: c),
                if (controller.history.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 24),
                  _RecentScansStrip(
                    records: controller.history.take(4).toList(growable: false),
                    onSelect: controller.openHistoryRecord,
                    onViewAll: () =>
                        controller.setDestination(AppDestination.history),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveWorkstationBody extends StatelessWidget {
  const _ActiveWorkstationBody({
    required this.result,
    required this.controller,
    required this.onDropNewScan,
    required this.onExportPdf,
    required this.onExportPng,
  });

  final DiagnosisResult result;
  final NeuroGuardController controller;
  final ScanFileCallback onDropNewScan;
  final VoidCallback onExportPdf;
  final VoidCallback onExportPng;

  @override
  Widget build(BuildContext context) {
    final viewer = DiagnosticViewer(
      result: result,
      showOverlay: controller.showOverlay,
      maskOpacity: controller.maskOpacity,
      showBoundingBox: controller.showBoundingBox,
      onShowOverlayChanged: controller.setShowOverlay,
      onMaskOpacityChanged: controller.setMaskOpacity,
      onShowBoundingBoxChanged: controller.setShowBoundingBox,
      onDropNewScan: onDropNewScan,
      isBusy: controller.isAnalyzing,
    );

    final metricsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DiagnosisBadgeCard(result: result),
        const SizedBox(height: 14),
        ProbabilityBarsCard(result: result),
        const SizedBox(height: 14),
        MetricsCard(result: result),
        const SizedBox(height: 14),
        _QuickExportCard(
          isExporting: controller.isExporting,
          onExportPdf: onExportPdf,
          onExportPng: onExportPng,
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          final double panelWidth =
              (constraints.maxWidth * 0.37).clamp(365.0, 445.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: viewer),
              const SizedBox(width: 18),
              SizedBox(width: panelWidth, child: metricsColumn),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            viewer,
            const SizedBox(height: 16),
            metricsColumn,
          ],
        );
      },
    );
  }
}

class _QuickExportCard extends StatelessWidget {
  const _QuickExportCard({
    required this.isExporting,
    required this.onExportPdf,
    required this.onExportPng,
  });

  final bool isExporting;
  final VoidCallback onExportPdf;
  final VoidCallback onExportPng;

  @override
  Widget build(BuildContext context) {
    return ClinicalCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Export Diagnostic Summary',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Includes original scan, segmented overlay, 4-class breakdown, metrics, timestamp, and disclaimer.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: isExporting ? null : onExportPdf,
                  icon: isExporting
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined, size: 17),
                  label: const Text('Export PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isExporting ? null : onExportPng,
                  icon: const Icon(Icons.image_outlined, size: 17),
                  label: const Text('Export PNG'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExportReportMenuButton extends StatelessWidget {
  const _ExportReportMenuButton({
    required this.isExporting,
    required this.onExportPdf,
    required this.onExportPng,
  });

  final bool isExporting;
  final VoidCallback onExportPdf;
  final VoidCallback onExportPng;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      enabled: !isExporting,
      tooltip: 'Export diagnostic report',
      onSelected: (value) {
        if (value == 'pdf') {
          onExportPdf();
        } else if (value == 'png') {
          onExportPng();
        }
      },
      itemBuilder: (context) => const <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'pdf',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.picture_as_pdf_outlined, size: 20),
            title: Text('Export PDF Report'),
            subtitle: Text('A4 clinical summary sheet'),
          ),
        ),
        PopupMenuItem<String>(
          value: 'png',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.image_outlined, size: 20),
            title: Text('Export PNG Card'),
            subtitle: Text('High-resolution diagnostic image'),
          ),
        ),
      ],
      child: AbsorbPointer(
        child: FilledButton.icon(
          onPressed: isExporting ? null : () {},
          icon: isExporting
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_outlined, size: 18),
          label: Text(isExporting ? 'Exporting…' : 'Export Report'),
        ),
      ),
    );
  }
}

class _AnalyzingStateCard extends StatelessWidget {
  const _AnalyzingStateCard({required this.backendLabel});

  final String backendLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return ClinicalCard(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 72),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              strokeWidth: 3.5,
              color: c.accent,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Running Unified Brain MRI Analysis…',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Resizing to 256 × 256 RGB [0.0, 1.0] and executing seg_out + cls_out on $backendLabel.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PipelineOverviewStrip extends StatelessWidget {
  const _PipelineOverviewStrip({required this.colors});

  final ClinicalColors colors;

  @override
  Widget build(BuildContext context) {
    final steps = <({String step, IconData icon, String title, String detail})>[
      (
        step: '01',
        icon: Icons.tune_rounded,
        title: 'Strict Normalization',
        detail: 'EXIF-corrected decode, 256 × 256 RGB resize, float32 ÷ 255.0.',
      ),
      (
        step: '02',
        icon: Icons.memory_rounded,
        title: 'Client-Side Inference',
        detail: 'Pure TFLITE_BUILTINS dual-head model via native FFI or Web WASM.',
      ),
      (
        step: '03',
        icon: Icons.layers_outlined,
        title: 'Quantitative Overlay',
        detail: 'Binary mask (> 0.5), tight bounding box, relative area %, PDF/PNG export.',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cards = steps.map((s) {
          return ClinicalCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colors.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(s.icon, size: 19, color: colors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'STEP ${s.step} · ${s.title.toUpperCase()}',
                        style: TextStyle(
                          color: colors.accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.detail,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                              fontSize: 12.5,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(growable: false);

        if (constraints.maxWidth >= 820) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: cards[0]),
                const SizedBox(width: 12),
                Expanded(child: cards[1]),
                const SizedBox(width: 12),
                Expanded(child: cards[2]),
              ],
            ),
          );
        }
        return Column(
          children: <Widget>[
            cards[0],
            const SizedBox(height: 10),
            cards[1],
            const SizedBox(height: 10),
            cards[2],
          ],
        );
      },
    );
  }
}

class _RecentScansStrip extends StatelessWidget {
  const _RecentScansStrip({
    required this.records,
    required this.onSelect,
    required this.onViewAll,
  });

  final List<ScanRecord> records;
  final ValueChanged<ScanRecord> onSelect;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              'Recent Local Scans',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: onViewAll,
              icon: const Icon(Icons.history, size: 17),
              label: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 1000
                ? 4
                : constraints.maxWidth >= 600
                    ? 2
                    : 1;
            const gap = 12.0;
            final cardW = (constraints.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: records.map((rec) {
                final tone = rec.predictedClass.semanticColor(c);
                return SizedBox(
                  width: cardW,
                  child: InkWell(
                    onTap: () => onSelect(rec),
                    borderRadius: BorderRadius.circular(12),
                    child: ClinicalCard(
                      padding: const EdgeInsets.all(10),
                      borderRadius: 12,
                      child: Row(
                        children: <Widget>[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: 54,
                              height: 54,
                              color: c.viewerBackdrop,
                              child: Image.memory(
                                rec.decodeImageBytes(),
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  rec.predictedClass.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: tone,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  rec.fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: c.textPrimary),
                                ),
                                Text(
                                  '${rec.topConfidencePercent.toStringAsFixed(1)}% · ${DateFormatters.shortDate(rec.analyzedAt)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        fontSize: 11,
                                        fontFeatures: const <FontFeature>[
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}

class _ErrorAlertBanner extends StatelessWidget {
  const _ErrorAlertBanner({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.glioma.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.glioma.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.error_outline_rounded, color: c.glioma, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: c.glioma,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: c.textPrimary,
                      ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
