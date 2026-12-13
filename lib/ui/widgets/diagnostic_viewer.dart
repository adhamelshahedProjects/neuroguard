import 'dart:ui' show FontFeature;

import 'dart:math' as math;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../core/utils/platform_capabilities.dart';
import '../../models/bounding_box.dart';
import '../../models/diagnosis_result.dart';
import 'clinical_card.dart';
import 'mri_upload_zone.dart';

/// Interactive radiological MRI viewer with aligned segmentation mask blending,
/// live opacity slider (0%–100%), toggleable bounding box, zoom/pan, and reset.
class DiagnosticViewer extends StatefulWidget {
  const DiagnosticViewer({
    super.key,
    required this.result,
    required this.showOverlay,
    required this.maskOpacity,
    required this.showBoundingBox,
    required this.onShowOverlayChanged,
    required this.onMaskOpacityChanged,
    required this.onShowBoundingBoxChanged,
    required this.onDropNewScan,
    required this.isBusy,
  });

  final DiagnosisResult result;
  final bool showOverlay;
  final double maskOpacity;
  final bool showBoundingBox;
  final ValueChanged<bool> onShowOverlayChanged;
  final ValueChanged<double> onMaskOpacityChanged;
  final ValueChanged<bool> onShowBoundingBoxChanged;
  final ScanFileCallback onDropNewScan;
  final bool isBusy;

  @override
  State<DiagnosticViewer> createState() => _DiagnosticViewerState();
}

class _DiagnosticViewerState extends State<DiagnosticViewer> {
  static const double _minScale = 0.85;
  static const double _maxScale = 6.0;

  final TransformationController _transformController =
      TransformationController();
  double _currentScale = 1.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_syncScale);
  }

  @override
  void didUpdateWidget(covariant DiagnosticViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.id != widget.result.id) {
      _resetView();
    }
  }

  @override
  void dispose() {
    _transformController.removeListener(_syncScale);
    _transformController.dispose();
    super.dispose();
  }

  void _syncScale() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    if ((scale - _currentScale).abs() > 0.01) {
      setState(() => _currentScale = scale);
    }
  }

  void _applyZoomFactor(double factor, Size viewportSize) {
    final nextScale = (_currentScale * factor).clamp(_minScale, _maxScale);
    if ((nextScale - _currentScale).abs() < 0.005) return;

    final current = _transformController.value;
    final ratio = nextScale / _currentScale;
    final cx = viewportSize.width / 2;
    final cy = viewportSize.height / 2;
    final currentTx = current.storage[12];
    final currentTy = current.storage[13];

    final nextTx = cx - (cx - currentTx) * ratio;
    final nextTy = cy - (cy - currentTy) * ratio;

    final updated = Matrix4.diagonal3Values(nextScale, nextScale, 1.0)
      ..setTranslationRaw(nextTx, nextTy, 0.0);
    _transformController.value = updated;
  }

  void _toggleDoubleTapZoom(Size viewportSize) {
    if (_currentScale > 1.25) {
      _resetView();
    } else {
      _applyZoomFactor(2.2, viewportSize);
    }
  }

  void _resetView() {
    _transformController.value = Matrix4.identity();
    if (_currentScale != 1.0) {
      setState(() => _currentScale = 1.0);
    }
  }

  Future<void> _handleDrop(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    if (widget.isBusy || details.files.isEmpty) return;
    final file = details.files.first;
    if (!MriPickerActions.hasAllowedExtension(file.name)) return;
    final bytes = await file.readAsBytes();
    await widget.onDropNewScan(bytes, file.name);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final result = widget.result;
    final hasRegion = result.hasDetectedRegion;
    final opacityPct = (widget.maskOpacity * 100).round();
    final isCompact =
        MediaQuery.sizeOf(context).width < NeuroGuardConstants.compactBreakpoint;

    final viewerCard = ClinicalCard(
      padding: EdgeInsets.zero,
      borderColor: _isDragging ? c.accent : c.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Header metadata strip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: <Widget>[
                Icon(Icons.biotech_outlined, size: 18, color: c.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        result.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        'Source ${result.imageWidth} × ${result.imageHeight} px · '
                        'Model 256 × 256 RGB',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.surfaceSubtle,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: c.border),
                  ),
                  child: Text(
                    '${(_currentScale * 100).round()}%',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Radiological canvas
          Container(
            height: isCompact ? 340 : 490,
            color: c.viewerBackdrop,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewportSize = constraints.biggest;
                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    GestureDetector(
                      onDoubleTap: () => _toggleDoubleTapZoom(viewportSize),
                      child: InteractiveViewer(
                        transformationController: _transformController,
                        minScale: _minScale,
                        maxScale: _maxScale,
                        boundaryMargin: const EdgeInsets.all(140),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                width: math.max(1, result.imageWidth).toDouble(),
                                height:
                                    math.max(1, result.imageHeight).toDouble(),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: <Widget>[
                                    // Original oriented MRI slice
                                    Image.memory(
                                      result.displayImageBytes,
                                      fit: BoxFit.fill,
                                      gaplessPlayback: true,
                                      filterQuality: FilterQuality.medium,
                                    ),
                                    // Smooth bilinear segmentation overlay aligned strictly to full MRI extent
                                    if (hasRegion &&
                                        widget.showOverlay &&
                                        result.maskOverlayPngBytes != null &&
                                        widget.maskOpacity > 0.0)
                                      IgnorePointer(
                                        child: Opacity(
                                          opacity:
                                              widget.maskOpacity.clamp(0.0, 1.0),
                                          child: Image.memory(
                                            result.maskOverlayPngBytes!,
                                            fit: BoxFit.fill,
                                            gaplessPlayback: true,
                                            filterQuality: FilterQuality.high,
                                          ),
                                        ),
                                      ),
                                    // Toggleable tight bounding box & confidence label
                                    if (hasRegion &&
                                        widget.showBoundingBox &&
                                        result.boundingBox != null)
                                      IgnorePointer(
                                        child: CustomPaint(
                                          painter: _TumorBoundingBoxPainter(
                                            box: result.boundingBox!,
                                            label:
                                                '${result.predictedClass.label} '
                                                '${result.topConfidencePercent.toStringAsFixed(1)}%',
                                            strokeColor:
                                                result.predictedClass.contourColor,
                                            badgeColor:
                                                result.predictedClass.overlayColor,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Clear status pill when No Tumor / zero active pixels
                    if (!hasRegion)
                      Positioned(
                        left: 14,
                        bottom: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC041B15),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: c.noTumor.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.check_circle_outline,
                                size: 15,
                                color: c.noTumor,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                '${NeuroGuardConstants.noTumorRegionLabel} · 0.00% area',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Floating zoom & reset toolbar
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xCC091324),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _CanvasIconButton(
                              tooltip: 'Zoom out',
                              icon: Icons.remove,
                              onPressed: () =>
                                  _applyZoomFactor(1 / 1.35, viewportSize),
                            ),
                            _CanvasIconButton(
                              tooltip: 'Reset view (or double-tap)',
                              icon: Icons.center_focus_strong_outlined,
                              onPressed: _resetView,
                            ),
                            _CanvasIconButton(
                              tooltip: 'Zoom in',
                              icon: Icons.add,
                              onPressed: () =>
                                  _applyZoomFactor(1.35, viewportSize),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Drag-to-replace translucent highlight
                    if (_isDragging)
                      Container(
                        color: const Color(0xBB050D1A),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.file_download_outlined,
                              size: 44,
                              color: c.accent,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Drop MRI scan to replace & analyze',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),

          // Interactive overlay controls footer bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(13),
              ),
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Wrap(
              spacing: 20,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _ToggleControl(
                  label: 'Segmentation Overlay',
                  value: hasRegion && widget.showOverlay,
                  enabled: hasRegion,
                  onChanged: widget.onShowOverlayChanged,
                ),
                _ToggleControl(
                  label: 'Bounding Box',
                  value: hasRegion && widget.showBoundingBox,
                  enabled: hasRegion,
                  onChanged: widget.onShowBoundingBoxChanged,
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 190, maxWidth: 270),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Opacity',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: hasRegion ? c.textSecondary : c.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Slider(
                          value: widget.maskOpacity,
                          min: 0.0,
                          max: 1.0,
                          divisions: 100,
                          label: '$opacityPct%',
                          onChanged: hasRegion && widget.showOverlay
                              ? widget.onMaskOpacityChanged
                              : null,
                        ),
                      ),
                      SizedBox(
                        width: 38,
                        child: Text(
                          '$opacityPct%',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: hasRegion ? c.textPrimary : c.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!PlatformCapabilities.supportsDragAndDrop) return viewerCard;

    return DropTarget(
      enable: !widget.isBusy,
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: _handleDrop,
      child: viewerCard,
    );
  }
}

class _ToggleControl extends StatelessWidget {
  const _ToggleControl({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: 28,
          child: FittedBox(
            fit: BoxFit.contain,
            child: Switch(
              value: value,
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: enabled ? c.textPrimary : c.textMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CanvasIconButton extends StatelessWidget {
  const _CanvasIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

class _TumorBoundingBoxPainter extends CustomPainter {
  const _TumorBoundingBoxPainter({
    required this.box,
    required this.label,
    required this.strokeColor,
    required this.badgeColor,
  });

  final TumorBoundingBox box;
  final String label;
  final Color strokeColor;
  final Color badgeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (math.max(size.width, size.height) / 512.0).clamp(0.45, 4.5);
    final rect = Rect.fromLTRB(
      box.leftNorm * size.width,
      box.topNorm * size.height,
      box.rightNorm * size.width,
      box.bottomNorm * size.height,
    );

    // Subtle full perimeter box
    final borderPaint = Paint()
      ..color = strokeColor.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale;
    canvas.drawRect(rect, borderPaint);

    // Bold tactical corner brackets
    final double cornerLen = math.min(
      14.0 * scale,
      math.min(rect.width, rect.height) * 0.35,
    );
    final bracketPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * scale
      ..strokeCap = StrokeCap.square;

    if (cornerLen > 2) {
      // Top-left
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(cornerLen, 0), bracketPaint);
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(0, cornerLen), bracketPaint);
      // Top-right
      canvas.drawLine(rect.topRight, rect.topRight + Offset(-cornerLen, 0), bracketPaint);
      canvas.drawLine(rect.topRight, rect.topRight + Offset(0, cornerLen), bracketPaint);
      // Bottom-left
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + Offset(cornerLen, 0), bracketPaint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + Offset(0, -cornerLen), bracketPaint);
      // Bottom-right
      canvas.drawLine(rect.bottomRight, rect.bottomRight + Offset(-cornerLen, 0), bracketPaint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight + Offset(0, -cornerLen), bracketPaint);
    }

    // Label chip anchored above the box (or tucked inside if near the top border)
    final fontSize = 13.0 * scale;
    final hPad = 8.0 * scale;
    final vPad = 4.0 * scale;

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: size.width - 8 * scale);

    final pillW = tp.width + hPad * 2;
    final pillH = tp.height + vPad * 2;
    final double left = rect.left.clamp(2.0 * scale, math.max(2.0 * scale, size.width - pillW - 2.0 * scale));
    final double top = rect.top - pillH - 4.0 * scale >= 2.0 * scale
        ? rect.top - pillH - 4.0 * scale
        : rect.top + 4.0 * scale;

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, pillW, pillH),
      Radius.circular(5.0 * scale),
    );
    canvas.drawRRect(pillRect, Paint()..color = badgeColor.withValues(alpha: 0.94));
    tp.paint(canvas, Offset(left + hPad, top + vPad));
  }

  @override
  bool shouldRepaint(covariant _TumorBoundingBoxPainter oldDelegate) {
    return box != oldDelegate.box ||
        label != oldDelegate.label ||
        strokeColor != oldDelegate.strokeColor ||
        badgeColor != oldDelegate.badgeColor;
  }
}
