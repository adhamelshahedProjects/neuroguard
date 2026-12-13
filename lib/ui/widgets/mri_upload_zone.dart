import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../core/utils/platform_capabilities.dart';

typedef ScanFileCallback = Future<void> Function(
  Uint8List bytes,
  String fileName,
);

/// Shared JPG/PNG picker and mobile camera/gallery capture helpers.
class MriPickerActions {
  const MriPickerActions._();

  static final ImagePicker _imagePicker = ImagePicker();

  static Future<void> pickFromFiles(
    BuildContext context,
    ScanFileCallback onSelected,
  ) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Select Brain MRI Scan (JPG / PNG)',
        type: FileType.custom,
        allowedExtensions: NeuroGuardConstants.supportedExtensions,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        if (context.mounted) {
          _showNotice(
            context,
            'Could not read image bytes for "${file.name}". Please try another file.',
          );
        }
        return;
      }
      await onSelected(bytes, file.name);
    } catch (e) {
      if (context.mounted) {
        _showNotice(context, 'File selection failed: $e');
      }
    }
  }

  static Future<void> pickFromCamera(
    BuildContext context,
    ScanFileCallback onSelected,
  ) async {
    await _pickFromImageSource(context, ImageSource.camera, onSelected);
  }

  static Future<void> pickFromGallery(
    BuildContext context,
    ScanFileCallback onSelected,
  ) async {
    await _pickFromImageSource(context, ImageSource.gallery, onSelected);
  }

  static Future<void> _pickFromImageSource(
    BuildContext context,
    ImageSource source,
    ScanFileCallback onSelected,
  ) async {
    try {
      final picked = await _imagePicker.pickImage(source: source);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final fallbackName = source == ImageSource.camera
          ? 'mri_camera_capture.jpg'
          : 'mri_gallery_scan.jpg';
      final name = picked.name.isNotEmpty ? picked.name : fallbackName;
      await onSelected(bytes, name);
    } catch (e) {
      if (context.mounted) {
        final label = source == ImageSource.camera ? 'Camera' : 'Gallery';
        _showNotice(context, '$label import failed: $e');
      }
    }
  }

  static bool hasAllowedExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return true;
    final ext = fileName.substring(dot + 1).toLowerCase();
    return NeuroGuardConstants.supportedExtensions.contains(ext);
  }

  static void _showNotice(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Clean empty-state MRI upload surface supporting Drag & Drop (Web/Desktop),
/// File Picker (all platforms), and Camera / Gallery capture (Mobile).
class MriUploadZone extends StatefulWidget {
  const MriUploadZone({
    super.key,
    required this.onFileSelected,
    required this.isBusy,
  });

  final ScanFileCallback onFileSelected;
  final bool isBusy;

  @override
  State<MriUploadZone> createState() => _MriUploadZoneState();
}

class _MriUploadZoneState extends State<MriUploadZone> {
  bool _isDragging = false;
  bool _isHovered = false;

  Future<void> _handleDrop(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    if (widget.isBusy || details.files.isEmpty) return;

    final file = details.files.first;
    if (!MriPickerActions.hasAllowedExtension(file.name)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Unsupported file "${file.name}". Drop a JPG or PNG MRI image.',
            ),
          ),
        );
      return;
    }

    try {
      final bytes = await file.readAsBytes();
      await widget.onFileSelected(bytes, file.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Failed to read dropped file: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final supportsDrop = PlatformCapabilities.supportsDragAndDrop;
    final isMobile = PlatformCapabilities.supportsCameraCapture;

    final borderColor = _isDragging
        ? c.accent
        : _isHovered
            ? c.accent.withValues(alpha: 0.65)
            : c.borderStrong;

    final bgColor = _isDragging
        ? c.accent.withValues(alpha: 0.11)
        : _isHovered
            ? c.accent.withValues(alpha: 0.04)
            : c.surface;

    final cardContent = MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        onTap: widget.isBusy
            ? null
            : () => MriPickerActions.pickFromFiles(context, widget.onFileSelected),
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 420),
          width: double.infinity,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: CustomPaint(
            painter: _DashedBorderPainter(
              color: borderColor,
              radius: 18,
              strokeWidth: _isDragging ? 2.4 : 1.5,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  // Stylized MRI reticle + brand shield icon preview
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: const Color(0xFF050D1A),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: c.accent.withValues(alpha: _isDragging ? 0.9 : 0.45),
                        width: 1.5,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: c.accent.withValues(alpha: 0.18),
                          blurRadius: 24,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(14),
                    child: _isDragging
                        ? Icon(Icons.file_download_outlined, size: 42, color: c.accent)
                        : Image.asset(
                            NeuroGuardConstants.logoMarkAssetPath,
                            fit: BoxFit.contain,
                          ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    _isDragging
                        ? 'Release to analyze MRI scan'
                        : 'Load a Brain MRI Scan',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Text(
                      supportsDrop
                          ? 'Drag and drop an axial, coronal, or sagittal MRI image here, or browse from your device. Inference runs entirely locally on your machine.'
                          : 'Import a brain MRI scan from your photo gallery, device files, or camera. Inference executes privately on-device.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: widget.isBusy
                            ? null
                            : () => MriPickerActions.pickFromFiles(
                                  context,
                                  widget.onFileSelected,
                                ),
                        icon: const Icon(Icons.upload_file_outlined, size: 19),
                        label: const Text('Select MRI File'),
                      ),
                      if (isMobile) ...<Widget>[
                        OutlinedButton.icon(
                          onPressed: widget.isBusy
                              ? null
                              : () => MriPickerActions.pickFromGallery(
                                    context,
                                    widget.onFileSelected,
                                  ),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Gallery'),
                        ),
                        OutlinedButton.icon(
                          onPressed: widget.isBusy
                              ? null
                              : () => MriPickerActions.pickFromCamera(
                                    context,
                                    widget.onFileSelected,
                                  ),
                          icon: const Icon(Icons.photo_camera_outlined, size: 18),
                          label: const Text('Camera'),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 28),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: const <Widget>[
                      _SpecPill(label: 'JPG / PNG'),
                      _SpecPill(label: 'Auto-resize 256 × 256 RGB'),
                      _SpecPill(label: 'Normalized [0.0, 1.0]'),
                      _SpecPill(label: '4-Class + Mask'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!supportsDrop) return cardContent;

    return DropTarget(
      enable: !widget.isBusy,
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: _handleDrop,
      child: cardContent,
    );
  }
}

class _SpecPill extends StatelessWidget {
  const _SpecPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: c.textSecondary,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    const double dashLength = 8;
    const double gapLength = 6;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return color != oldDelegate.color ||
        radius != oldDelegate.radius ||
        strokeWidth != oldDelegate.strokeWidth;
  }
}
