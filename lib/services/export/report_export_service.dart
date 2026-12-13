import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' as fl;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/bounding_box.dart';
import '../../models/diagnosis_result.dart';
import '../../models/tumor_class.dart';
import '../postprocessing_service.dart';
import 'file_saver.dart';

/// Generates downloadable clinical diagnostic summary reports in both PDF and PNG formats.
class ReportExportService {
  const ReportExportService();

  /// Generates a clean A4 clinical PDF report and triggers browser download
  /// (Web) or native save/share sheet (Mobile & Desktop).
  Future<String> exportPdf({
    required DiagnosisResult result,
    required double maskOpacity,
    required bool showBoundingBox,
  }) async {
    final logoBytes = await _loadLogoMarkBytes();
    final rendered = await compute(
      _renderReportImagesWorker,
      _ReportImageRequest(
        sourceImageBytes: result.displayImageBytes,
        binaryMask: result.binaryMask,
        predictedClassIndex: result.predictedClass.index,
        maskOpacity: result.hasDetectedRegion
            ? (maskOpacity > 0.05 ? maskOpacity : NeuroGuardConstants.defaultMaskOpacity)
            : 0.0,
        showBoundingBox: showBoundingBox && result.hasDetectedRegion,
        boundingBox: result.boundingBox,
      ),
    );

    final doc = pw.Document(
      title: 'NeuroGuard Diagnostic Report - ${result.fileName}',
      author: NeuroGuardConstants.appName,
      subject: 'Brain MRI AI Decision-Support Summary',
    );

    final navy = pdf.PdfColor.fromInt(0xFF072B5F);
    final deepHeader = pdf.PdfColor.fromInt(0xFF050D1A);
    final cyan = pdf.PdfColor.fromInt(0xFF0694A2);
    final slateBg = pdf.PdfColor.fromInt(0xFFF3F6FA);
    final border = pdf.PdfColor.fromInt(0xFFD0DCE8);
    final textPrimary = pdf.PdfColor.fromInt(0xFF0B1C33);
    final textSecondary = pdf.PdfColor.fromInt(0xFF3E5672);
    final accentColor = _pdfClassColor(result.predictedClass);
    final accentBg = result.predictedClass.isTumor
        ? pdf.PdfColor.fromInt(0xFFFFF4EE)
        : pdf.PdfColor.fromInt(0xFFECFDF5);

    final logoImage = logoBytes != null ? pw.MemoryImage(logoBytes) : null;
    final originalImg = pw.MemoryImage(rendered.originalPng);
    final overlayImg = pw.MemoryImage(rendered.overlayPng);

    final ranked = result.rankedProbabilities;
    final bbox = result.boundingBox;
    final opacityPct = (rendered.appliedOpacity * 100).round();

    doc.addPage(
      pw.Page(
        pageFormat: pdf.PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: <pw.Widget>[
              // Brand header banner
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: pw.BoxDecoration(
                  color: deepHeader,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: <pw.Widget>[
                    pw.Row(
                      children: <pw.Widget>[
                        if (logoImage != null) ...<pw.Widget>[
                          pw.Image(logoImage, width: 38, height: 38),
                          pw.SizedBox(width: 12),
                        ],
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: <pw.Widget>[
                            pw.Text(
                              'NeuroGuard AI',
                              style: pw.TextStyle(
                                color: pdf.PdfColors.white,
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.SizedBox(height: 2),
                            pw.Text(
                              'Brain MRI Diagnostic Decision-Support Summary',
                              style: pw.TextStyle(
                                color: pdf.PdfColor.fromInt(0xFF7DDCE4),
                                fontSize: 9.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: <pw.Widget>[
                        pw.Text(
                          'REPORT TIMESTAMP',
                          style: pw.TextStyle(
                            color: pdf.PdfColor.fromInt(0xFF8FA8C6),
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          DateFormatters.reportTimestamp(result.analyzedAt),
                          style: pw.TextStyle(
                            color: pdf.PdfColors.white,
                            fontSize: 9.5,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'File: ${_asciiSafe(result.fileName)}',
                          style: pw.TextStyle(
                            color: pdf.PdfColor.fromInt(0xFFB4C6DC),
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // Primary diagnosis banner
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: pw.BoxDecoration(
                  color: accentBg,
                  border: pw.Border.all(color: accentColor, width: 1.2),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: <pw.Widget>[
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: <pw.Widget>[
                          pw.Text(
                            'PRIMARY CLASSIFICATION',
                            style: pw.TextStyle(
                              color: accentColor,
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            result.predictedClass.label,
                            style: pw.TextStyle(
                              color: textPrimary,
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            result.hasDetectedRegion
                                ? result.predictedClass.shortSummary
                                : NeuroGuardConstants.noTumorRegionLabel,
                            style: pw.TextStyle(
                              color: textSecondary,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: pw.BoxDecoration(
                        color: accentColor,
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                      ),
                      child: pw.Column(
                        children: <pw.Widget>[
                          pw.Text(
                            '${result.topConfidencePercent.toStringAsFixed(2)}%',
                            style: pw.TextStyle(
                              color: pdf.PdfColors.white,
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'CONFIDENCE',
                            style: pw.TextStyle(
                              color: pdf.PdfColors.white,
                              fontSize: 6.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Side-by-side MRI scan panels
              pw.Row(
                children: <pw.Widget>[
                  pw.Expanded(
                    child: _pdfImagePanel(
                      title: 'Original MRI Scan',
                      subtitle: '${result.imageWidth} x ${result.imageHeight} px',
                      image: originalImg,
                      borderColor: border,
                      titleColor: textPrimary,
                      subtitleColor: textSecondary,
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _pdfImagePanel(
                      title: 'Segmented Overlay',
                      subtitle: result.hasDetectedRegion
                          ? 'Mask > 0.5 | Opacity $opacityPct%'
                          : NeuroGuardConstants.noTumorRegionLabel,
                      image: overlayImg,
                      borderColor: border,
                      titleColor: textPrimary,
                      subtitleColor: textSecondary,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // Ranked 4-class probabilities
              pw.Text(
                '4-CLASS PROBABILITY BREAKDOWN (RANKED)',
                style: pw.TextStyle(
                  color: navy,
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: slateBg,
                  border: pw.Border.all(color: border),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Column(
                  children: ranked.map((entry) {
                    final barColor = _pdfClassColor(entry.tumorClass);
                    final isTop = entry.tumorClass == result.predictedClass;
                    final fillFlex = (entry.probability * 1000).round().clamp(0, 1000);
                    final emptyFlex = (1000 - fillFlex).clamp(0, 1000);
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 4),
                      child: pw.Column(
                        children: <pw.Widget>[
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: <pw.Widget>[
                              pw.Text(
                                '${entry.tumorClass.label} (Index ${entry.tumorClass.index})',
                                style: pw.TextStyle(
                                  color: textPrimary,
                                  fontSize: 9.5,
                                  fontWeight: isTop
                                      ? pw.FontWeight.bold
                                      : pw.FontWeight.normal,
                                ),
                              ),
                              pw.Text(
                                '${entry.percentage.toStringAsFixed(2)}%',
                                style: pw.TextStyle(
                                  color: isTop ? barColor : textSecondary,
                                  fontSize: 9.5,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 3),
                          pw.Container(
                            height: 7,
                            decoration: pw.BoxDecoration(
                              color: pdf.PdfColor.fromInt(0xFFDDE6F0),
                              borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(4),
                              ),
                            ),
                            child: pw.Row(
                              children: <pw.Widget>[
                                if (fillFlex > 0)
                                  pw.Expanded(
                                    flex: fillFlex,
                                    child: pw.Container(
                                      decoration: pw.BoxDecoration(
                                        color: barColor,
                                        borderRadius: const pw.BorderRadius.all(
                                          pw.Radius.circular(4),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (emptyFlex > 0)
                                  pw.Expanded(flex: emptyFlex, child: pw.SizedBox()),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
              pw.SizedBox(height: 16),

              // Quantitative metrics table
              pw.Text(
                'QUANTITATIVE SEGMENTATION & INFERENCE METRICS',
                style: pw.TextStyle(
                  color: navy,
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: border, width: 0.7),
                columnWidths: const <int, pw.TableColumnWidth>{
                  0: pw.FlexColumnWidth(2.2),
                  1: pw.FlexColumnWidth(2.8),
                  2: pw.FlexColumnWidth(2.2),
                  3: pw.FlexColumnWidth(2.3),
                },
                children: <pw.TableRow>[
                  _pdfMetricRow(
                    'Relative Tumor Area',
                    '${result.relativeAreaPercent.toStringAsFixed(2)}%',
                    'Active Mask Pixels',
                    '${result.activeMaskPixels} / ${NeuroGuardConstants.totalMaskPixels}',
                    slateBg,
                    textPrimary,
                    textSecondary,
                  ),
                  _pdfMetricRow(
                    'Bounding Box (256px)',
                    bbox != null
                        ? '(${bbox.minX}, ${bbox.minY}) -> (${bbox.maxX}, ${bbox.maxY})'
                        : 'N/A (No Region)',
                    'Bounding Box Size',
                    bbox != null ? '${bbox.width} x ${bbox.height} px' : '0 x 0 px',
                    pdf.PdfColors.white,
                    textPrimary,
                    textSecondary,
                  ),
                  _pdfMetricRow(
                    'Model Input Tensor',
                    '[1, 256, 256, 3] float32 RGB',
                    'Mask Threshold',
                    'seg_out > ${NeuroGuardConstants.maskThreshold}',
                    slateBg,
                    textPrimary,
                    textSecondary,
                  ),
                  _pdfMetricRow(
                    'Inference Latency',
                    '${result.latencyMs} ms',
                    'Runtime Backend',
                    _asciiSafe(result.backendLabel),
                    pdf.PdfColors.white,
                    textPrimary,
                    textSecondary,
                  ),
                ],
              ),

              pw.Spacer(),

              // Mandatory medical disclaimer footer
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: pw.BoxDecoration(
                  color: pdf.PdfColor.fromInt(0xFFEAF2F8),
                  border: pw.Border(left: pw.BorderSide(color: cyan, width: 3)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: <pw.Widget>[
                    pw.Text(
                      'MEDICAL DISCLAIMER',
                      style: pw.TextStyle(
                        color: navy,
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      NeuroGuardConstants.medicalDisclaimer,
                      style: pw.TextStyle(
                        color: textPrimary,
                        fontSize: 8.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    final bytes = await doc.save();
    final stem = DateFormatters.sanitizeStem(result.fileName);
    final stamp = DateFormatters.fileTimestamp(result.analyzedAt);
    final fileName = 'NeuroGuard_Report_${stem}_$stamp.pdf';

    await Printing.sharePdf(bytes: bytes, filename: fileName);
    return fileName;
  }

  /// Renders a standalone high-resolution (`1200 x 1540`) PNG diagnostic summary
  /// card using `dart:ui` so it works identically across Web, Desktop, and Mobile.
  Future<String?> exportPng({
    required DiagnosisResult result,
    required double maskOpacity,
    required bool showBoundingBox,
  }) async {
    final rendered = await compute(
      _renderReportImagesWorker,
      _ReportImageRequest(
        sourceImageBytes: result.displayImageBytes,
        binaryMask: result.binaryMask,
        predictedClassIndex: result.predictedClass.index,
        maskOpacity: result.hasDetectedRegion
            ? (maskOpacity > 0.05 ? maskOpacity : NeuroGuardConstants.defaultMaskOpacity)
            : 0.0,
        showBoundingBox: showBoundingBox && result.hasDetectedRegion,
        boundingBox: result.boundingBox,
      ),
    );

    final logoBytes = await _loadLogoMarkBytes();
    final ui.Image? logoUi =
        logoBytes != null ? await _decodeUiImage(logoBytes) : null;
    final ui.Image origUi = await _decodeUiImage(rendered.originalPng);
    final ui.Image segUi = await _decodeUiImage(rendered.overlayPng);

    const double width = 1200;
    const double height = 1520;
    const double pad = 48;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, width, height));

    // White clinical page background
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, width, height),
      ui.Paint()..color = const fl.Color(0xFFF4F7FB),
    );

    // Header band
    final headerRect = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(pad, pad, width - pad * 2, 138),
      const ui.Radius.circular(18),
    );
    canvas.drawRRect(
      headerRect,
      ui.Paint()..color = const fl.Color(0xFF050D1A),
    );

    double titleX = pad + 32;
    if (logoUi != null) {
      _drawImageContained(
        canvas,
        logoUi,
        ui.Rect.fromLTWH(pad + 28, pad + 26, 86, 86),
      );
      titleX = pad + 132;
    }

    _paintText(
      canvas,
      'NeuroGuard AI',
      ui.Offset(titleX, pad + 36),
      const fl.TextStyle(
        color: fl.Color(0xFFFFFFFF),
        fontSize: 34,
        fontWeight: fl.FontWeight.w700,
      ),
      maxWidth: 520,
    );
    _paintText(
      canvas,
      'Clinical Brain MRI Diagnostic Summary Card',
      ui.Offset(titleX, pad + 82),
      const fl.TextStyle(
        color: fl.Color(0xFF67DCE6),
        fontSize: 18,
        fontWeight: fl.FontWeight.w500,
      ),
      maxWidth: 560,
    );

    _paintText(
      canvas,
      DateFormatters.clinicalTimestamp(result.analyzedAt),
      ui.Offset(width - pad - 360, pad + 46),
      const fl.TextStyle(
        color: fl.Color(0xFFFFFFFF),
        fontSize: 18,
        fontWeight: fl.FontWeight.w600,
      ),
      maxWidth: 328,
      align: fl.TextAlign.right,
    );
    _paintText(
      canvas,
      result.fileName,
      ui.Offset(width - pad - 360, pad + 78),
      const fl.TextStyle(
        color: fl.Color(0xFFA9BED6),
        fontSize: 15,
      ),
      maxWidth: 328,
      align: fl.TextAlign.right,
      maxLines: 1,
    );

    // Primary diagnosis banner
    final classColor = result.predictedClass.overlayColor;
    final bannerTop = pad + 162.0;
    final bannerRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(pad, bannerTop, width - pad * 2, 128),
      const ui.Radius.circular(16),
    );
    canvas.drawRRect(
      bannerRect,
      ui.Paint()
        ..color = result.predictedClass.isTumor
            ? const fl.Color(0xFFFFF5F0)
            : const fl.Color(0xFFECFDF5),
    );
    canvas.drawRRect(
      bannerRect,
      ui.Paint()
        ..color = classColor
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    _paintText(
      canvas,
      'PRIMARY DIAGNOSIS',
      ui.Offset(pad + 30, bannerTop + 20),
      fl.TextStyle(
        color: classColor,
        fontSize: 13,
        fontWeight: fl.FontWeight.w800,
        letterSpacing: 1.1,
      ),
      maxWidth: 500,
    );
    _paintText(
      canvas,
      result.predictedClass.label,
      ui.Offset(pad + 30, bannerTop + 40),
      const fl.TextStyle(
        color: fl.Color(0xFF0B1C33),
        fontSize: 38,
        fontWeight: fl.FontWeight.w800,
      ),
      maxWidth: 680,
    );
    _paintText(
      canvas,
      result.hasDetectedRegion
          ? result.predictedClass.shortSummary
          : NeuroGuardConstants.noTumorRegionLabel,
      ui.Offset(pad + 30, bannerTop + 89),
      const fl.TextStyle(
        color: fl.Color(0xFF3E5672),
        fontSize: 17,
      ),
      maxWidth: 740,
      maxLines: 1,
    );

    final badgeRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(width - pad - 228, bannerTop + 26, 198, 76),
      const ui.Radius.circular(12),
    );
    canvas.drawRRect(badgeRect, ui.Paint()..color = classColor);
    _paintText(
      canvas,
      '${result.topConfidencePercent.toStringAsFixed(2)}%',
      ui.Offset(width - pad - 228, bannerTop + 36),
      const fl.TextStyle(
        color: fl.Color(0xFFFFFFFF),
        fontSize: 31,
        fontWeight: fl.FontWeight.w800,
      ),
      maxWidth: 198,
      align: fl.TextAlign.center,
    );
    _paintText(
      canvas,
      'CONFIDENCE',
      ui.Offset(width - pad - 228, bannerTop + 76),
      const fl.TextStyle(
        color: fl.Color(0xFFFFFFFF),
        fontSize: 12,
        fontWeight: fl.FontWeight.w700,
        letterSpacing: 1.0,
      ),
      maxWidth: 198,
      align: fl.TextAlign.center,
    );

    // Side-by-side MRI cards
    final imgRowTop = bannerTop + 154;
    const double gap = 24;
    final double cardW = (width - pad * 2 - gap) / 2;
    const double cardH = 478;

    _drawScanCard(
      canvas: canvas,
      rect: ui.Rect.fromLTWH(pad, imgRowTop, cardW, cardH),
      title: 'Original MRI Scan',
      subtitle: '${result.imageWidth} × ${result.imageHeight} px',
      image: origUi,
    );
    _drawScanCard(
      canvas: canvas,
      rect: ui.Rect.fromLTWH(pad + cardW + gap, imgRowTop, cardW, cardH),
      title: 'Segmented Overlay',
      subtitle: result.hasDetectedRegion
          ? 'seg_out > 0.5 · ${(rendered.appliedOpacity * 100).round()}% opacity'
          : NeuroGuardConstants.noTumorRegionLabel,
      image: segUi,
    );

    // Ranked 4-class breakdown card
    final probTop = imgRowTop + cardH + 26;
    const double probH = 264;
    final probRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(pad, probTop, width - pad * 2, probH),
      const ui.Radius.circular(16),
    );
    canvas.drawRRect(probRect, ui.Paint()..color = const fl.Color(0xFFFFFFFF));
    canvas.drawRRect(
      probRect,
      ui.Paint()
        ..color = const fl.Color(0xFFD0DCE8)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    _paintText(
      canvas,
      '4-CLASS PROBABILITY BREAKDOWN',
      ui.Offset(pad + 28, probTop + 22),
      const fl.TextStyle(
        color: fl.Color(0xFF072B5F),
        fontSize: 15,
        fontWeight: fl.FontWeight.w800,
        letterSpacing: 0.9,
      ),
      maxWidth: 600,
    );

    final ranked = result.rankedProbabilities;
    final barFullW = width - pad * 2 - 56;
    for (int i = 0; i < ranked.length; i++) {
      final entry = ranked[i];
      final y = probTop + 58 + i * 48.0;
      final barColor = entry.tumorClass.overlayColor;
      final isTop = entry.tumorClass == result.predictedClass;

      _paintText(
        canvas,
        entry.tumorClass.label,
        ui.Offset(pad + 28, y),
        fl.TextStyle(
          color: const fl.Color(0xFF0B1C33),
          fontSize: 18,
          fontWeight: isTop ? fl.FontWeight.w700 : fl.FontWeight.w500,
        ),
        maxWidth: 400,
      );
      _paintText(
        canvas,
        '${entry.percentage.toStringAsFixed(2)}%',
        ui.Offset(width - pad - 208, y),
        fl.TextStyle(
          color: isTop ? barColor : const fl.Color(0xFF3E5672),
          fontSize: 18,
          fontWeight: fl.FontWeight.w700,
        ),
        maxWidth: 180,
        align: fl.TextAlign.right,
      );

      final track = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(pad + 28, y + 26, barFullW, 12),
        const ui.Radius.circular(6),
      );
      canvas.drawRRect(track, ui.Paint()..color = const fl.Color(0xFFE3ECF5));

      final fillW = barFullW * entry.probability.clamp(0.0, 1.0);
      if (fillW > 2) {
        final fill = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(pad + 28, y + 26, fillW, 12),
          const ui.Radius.circular(6),
        );
        canvas.drawRRect(fill, ui.Paint()..color = barColor);
      }
    }

    // Quantitative metrics strip (4 cards)
    final metricsTop = probTop + probH + 24;
    const double metricH = 122;
    const double mGap = 16;
    final double metricW = (width - pad * 2 - mGap * 3) / 4;
    final bbox = result.boundingBox;

    final metricItems = <({String label, String value, String sub})>[
      (
        label: 'RELATIVE TUMOR AREA',
        value: '${result.relativeAreaPercent.toStringAsFixed(2)}%',
        sub: '${result.activeMaskPixels} / 65,536 px',
      ),
      (
        label: 'BOUNDING BOX',
        value: bbox != null ? bbox.sizeLabel : 'None',
        sub: bbox != null ? bbox.coordinatesLabel : 'No region active',
      ),
      (
        label: 'INPUT RESOLUTION',
        value: '256 × 256',
        sub: 'RGB float32 [0, 1]',
      ),
      (
        label: 'INFERENCE LATENCY',
        value: '${result.latencyMs} ms',
        sub: result.backendLabel,
      ),
    ];

    for (int i = 0; i < metricItems.length; i++) {
      final item = metricItems[i];
      final x = pad + i * (metricW + mGap);
      final r = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(x, metricsTop, metricW, metricH),
        const ui.Radius.circular(14),
      );
      canvas.drawRRect(r, ui.Paint()..color = const fl.Color(0xFFFFFFFF));
      canvas.drawRRect(
        r,
        ui.Paint()
          ..color = const fl.Color(0xFFD0DCE8)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      _paintText(
        canvas,
        item.label,
        ui.Offset(x + 18, metricsTop + 18),
        const fl.TextStyle(
          color: fl.Color(0xFF5D7490),
          fontSize: 12,
          fontWeight: fl.FontWeight.w700,
          letterSpacing: 0.7,
        ),
        maxWidth: metricW - 36,
      );
      _paintText(
        canvas,
        item.value,
        ui.Offset(x + 18, metricsTop + 44),
        const fl.TextStyle(
          color: fl.Color(0xFF0B1C33),
          fontSize: 26,
          fontWeight: fl.FontWeight.w800,
        ),
        maxWidth: metricW - 36,
        maxLines: 1,
      );
      _paintText(
        canvas,
        item.sub,
        ui.Offset(x + 18, metricsTop + 82),
        const fl.TextStyle(
          color: fl.Color(0xFF3E5672),
          fontSize: 13.5,
        ),
        maxWidth: metricW - 36,
        maxLines: 1,
      );
    }

    // Disclaimer footer
    final discTop = metricsTop + metricH + 26;
    final discRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(pad, discTop, width - pad * 2, 74),
      const ui.Radius.circular(12),
    );
    canvas.drawRRect(discRect, ui.Paint()..color = const fl.Color(0xFFE6EFF7));
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(pad, discTop, 8, 74),
        const ui.Radius.circular(4),
      ),
      ui.Paint()..color = const fl.Color(0xFF04909F),
    );
    _paintText(
      canvas,
      'MEDICAL DISCLAIMER: ${NeuroGuardConstants.medicalDisclaimer}',
      ui.Offset(pad + 26, discTop + 19),
      const fl.TextStyle(
        color: fl.Color(0xFF1D3550),
        fontSize: 15.5,
        height: 1.35,
        fontWeight: fl.FontWeight.w500,
      ),
      maxWidth: width - pad * 2 - 48,
      maxLines: 2,
    );

    final picture = recorder.endRecording();
    final ui.Image outputImage = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await outputImage.toByteData(format: ui.ImageByteFormat.png);

    logoUi?.dispose();
    origUi.dispose();
    segUi.dispose();
    outputImage.dispose();

    if (byteData == null) {
      throw StateError('Failed to encode diagnostic summary card as PNG.');
    }

    final pngBytes = byteData.buffer.asUint8List();
    final stem = DateFormatters.sanitizeStem(result.fileName);
    final stamp = DateFormatters.fileTimestamp(result.analyzedAt);
    final fileName = 'NeuroGuard_Summary_${stem}_$stamp.png';

    return saveBinaryFile(
      bytes: pngBytes,
      fileName: fileName,
      mimeType: 'image/png',
      extension: 'png',
    );
  }

  pw.Widget _pdfImagePanel({
    required String title,
    required String subtitle,
    required pw.MemoryImage image,
    required pdf.PdfColor borderColor,
    required pdf.PdfColor titleColor,
    required pdf.PdfColor subtitleColor,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: pw.BoxDecoration(
              color: pdf.PdfColor.fromInt(0xFFF3F6FA),
              borderRadius: const pw.BorderRadius.vertical(
                top: pw.Radius.circular(7),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: <pw.Widget>[
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    color: titleColor,
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  subtitle,
                  style: pw.TextStyle(
                    color: subtitleColor,
                    fontSize: 7.5,
                  ),
                ),
              ],
            ),
          ),
          pw.Container(
            height: 215,
            color: pdf.PdfColor.fromInt(0xFF040912),
            padding: const pw.EdgeInsets.all(6),
            child: pw.Center(
              child: pw.Image(image, fit: pw.BoxFit.contain),
            ),
          ),
        ],
      ),
    );
  }

  pw.TableRow _pdfMetricRow(
    String k1,
    String v1,
    String k2,
    String v2,
    pdf.PdfColor bg,
    pdf.PdfColor primary,
    pdf.PdfColor secondary,
  ) {
    return pw.TableRow(
      decoration: pw.BoxDecoration(color: bg),
      children: <pw.Widget>[
        _pdfCell(k1, secondary, bold: false),
        _pdfCell(v1, primary, bold: true),
        _pdfCell(k2, secondary, bold: false),
        _pdfCell(v2, primary, bold: true),
      ],
    );
  }

  pw.Widget _pdfCell(String text, pdf.PdfColor color, {required bool bold}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  void _drawScanCard({
    required ui.Canvas canvas,
    required ui.Rect rect,
    required String title,
    required String subtitle,
    required ui.Image image,
  }) {
    final rrect = ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(16));
    canvas.drawRRect(rrect, ui.Paint()..color = const fl.Color(0xFFFFFFFF));
    canvas.drawRRect(
      rrect,
      ui.Paint()
        ..color = const fl.Color(0xFFD0DCE8)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    _paintText(
      canvas,
      title,
      ui.Offset(rect.left + 20, rect.top + 16),
      const fl.TextStyle(
        color: fl.Color(0xFF0B1C33),
        fontSize: 19,
        fontWeight: fl.FontWeight.w700,
      ),
      maxWidth: rect.width - 40,
    );
    _paintText(
      canvas,
      subtitle,
      ui.Offset(rect.left + 20, rect.top + 42),
      const fl.TextStyle(
        color: fl.Color(0xFF5D7490),
        fontSize: 14,
      ),
      maxWidth: rect.width - 40,
      maxLines: 1,
    );

    final viewerRect = ui.Rect.fromLTWH(
      rect.left + 16,
      rect.top + 72,
      rect.width - 32,
      rect.height - 88,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(viewerRect, const ui.Radius.circular(10)),
      ui.Paint()..color = const fl.Color(0xFF040912),
    );
    _drawImageContained(canvas, image, viewerRect.deflate(8));
  }

  void _drawImageContained(ui.Canvas canvas, ui.Image image, ui.Rect bounds) {
    final double srcW = image.width.toDouble();
    final double srcH = image.height.toDouble();
    final double scale = math.min(bounds.width / srcW, bounds.height / srcH);
    final double dstW = srcW * scale;
    final double dstH = srcH * scale;
    final dstRect = ui.Rect.fromLTWH(
      bounds.left + (bounds.width - dstW) / 2,
      bounds.top + (bounds.height - dstH) / 2,
      dstW,
      dstH,
    );
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, srcW, srcH),
      dstRect,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
  }

  void _paintText(
    ui.Canvas canvas,
    String text,
    ui.Offset offset,
    fl.TextStyle style, {
    required double maxWidth,
    fl.TextAlign align = fl.TextAlign.left,
    int? maxLines,
  }) {
    final painter = fl.TextPainter(
      text: fl.TextSpan(text: text, style: style),
      textDirection: fl.TextDirection.ltr,
      textAlign: align,
      maxLines: maxLines,
      ellipsis: maxLines != null ? '…' : null,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  Future<ui.Image> _decodeUiImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  Future<Uint8List?> _loadLogoMarkBytes() async {
    try {
      final data = await rootBundle.load(NeuroGuardConstants.logoMarkAssetPath);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null;
    }
  }

  pdf.PdfColor _pdfClassColor(TumorClass tc) {
    switch (tc) {
      case TumorClass.glioma:
        return pdf.PdfColor.fromInt(0xFFDC2626);
      case TumorClass.meningioma:
        return pdf.PdfColor.fromInt(0xFFD97706);
      case TumorClass.pituitary:
        return pdf.PdfColor.fromInt(0xFFEA580C);
      case TumorClass.noTumor:
        return pdf.PdfColor.fromInt(0xFF059669);
    }
  }

  String _asciiSafe(String value) {
    return value.replaceAll(RegExp(r'[^\x20-\x7E]'), '_');
  }
}

class _ReportImageRequest {
  const _ReportImageRequest({
    required this.sourceImageBytes,
    required this.binaryMask,
    required this.predictedClassIndex,
    required this.maskOpacity,
    required this.showBoundingBox,
    this.boundingBox,
  });

  final Uint8List sourceImageBytes;
  final Uint8List binaryMask;
  final int predictedClassIndex;
  final double maskOpacity;
  final bool showBoundingBox;
  final TumorBoundingBox? boundingBox;
}

class _RenderedReportImages {
  const _RenderedReportImages({
    required this.originalPng,
    required this.overlayPng,
    required this.appliedOpacity,
  });

  final Uint8List originalPng;
  final Uint8List overlayPng;
  final double appliedOpacity;
}

_RenderedReportImages _renderReportImagesWorker(_ReportImageRequest req) {
  final predictedClass = TumorClass.fromIndex(req.predictedClassIndex);
  final originalPng = PostprocessingService.renderCompositePreviewPng(
    sourceImageBytes: req.sourceImageBytes,
    binaryMask: req.binaryMask,
    predictedClass: predictedClass,
    showOverlay: false,
    maskOpacity: 0.0,
    showBoundingBox: false,
  );
  final overlayPng = PostprocessingService.renderCompositePreviewPng(
    sourceImageBytes: req.sourceImageBytes,
    binaryMask: req.binaryMask,
    predictedClass: predictedClass,
    showOverlay: predictedClass.isTumor && req.maskOpacity > 0.0,
    maskOpacity: req.maskOpacity,
    showBoundingBox: req.showBoundingBox,
    boundingBox: req.boundingBox,
  );
  return _RenderedReportImages(
    originalPng: originalPng,
    overlayPng: overlayPng,
    appliedOpacity: req.maskOpacity,
  );
}
