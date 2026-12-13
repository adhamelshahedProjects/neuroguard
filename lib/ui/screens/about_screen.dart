import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../core/utils/platform_capabilities.dart';
import '../../models/tumor_class.dart';
import '../../state/neuroguard_controller.dart';
import '../widgets/clinical_card.dart';

/// Model specifications, verified tensor contract, runtime architecture,
/// and mandatory clinical disclaimer reference screen.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.controller});

  final NeuroGuardController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final isCompact =
        MediaQuery.sizeOf(context).width < NeuroGuardConstants.compactBreakpoint;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isCompact ? 16 : 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Brand Hero Card
              Container(
                padding: EdgeInsets.all(isCompact ? 20 : 28),
                decoration: BoxDecoration(
                  color: const Color(0xFF050D1A),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: c.accent.withValues(alpha: 0.35)),
                ),
                child: Wrap(
                  spacing: 24,
                  runSpacing: 18,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        NeuroGuardConstants.logoAssetPath,
                        width: isCompact ? 96 : 124,
                        height: isCompact ? 96 : 124,
                        fit: BoxFit.contain,
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '${NeuroGuardConstants.appName} v${NeuroGuardConstants.appVersion}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Cross-platform on-device brain MRI screening & tumor segmentation workstation powered by a unified TensorFlow Lite dual-head neural network.',
                            style: TextStyle(
                              color: Color(0xFFBBD0E6),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              _HeroTag(
                                label:
                                    'Target: ${PlatformCapabilities.platformDisplayName}',
                              ),
                              _HeroTag(
                                label: 'Backend: ${controller.backendLabel}',
                              ),
                              const _HeroTag(label: 'Pure TFLITE_BUILTINS'),
                              const _HeroTag(label: 'Zero Flex Delegates'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Mandatory Clinical Disclaimer Callout
              ClinicalCard(
                backgroundColor:
                    c.accent.withValues(alpha: context.isDarkMode ? 0.1 : 0.07),
                borderColor: c.accent.withValues(alpha: 0.45),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.shield_outlined, color: c.accent, size: 24),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Clinical Decision-Support & Research Disclaimer',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${NeuroGuardConstants.medicalDisclaimer} '
                            'This application is not a cleared medical device and must not be used as the sole basis for diagnosis, staging, treatment planning, or emergency triage. All inference runs strictly locally on the user device; MRI scans are never transmitted to an external server.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Verified Tensor Contract Table
              ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Verified TFLite Tensor Contract',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Model asset: ${NeuroGuardConstants.modelAssetPath} '
                      '(${NeuroGuardConstants.modelFileSizeLabel} · '
                      '${NeuroGuardConstants.modelTensorCount} tensors · '
                      '${NeuroGuardConstants.modelOpCount} ops)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor:
                            WidgetStateProperty.all(c.surfaceSubtle),
                        border: TableBorder.all(
                          color: c.border,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        columns: const <DataColumn>[
                          DataColumn(label: Text('Role')),
                          DataColumn(label: Text('Index / Signature')),
                          DataColumn(label: Text('Shape')),
                          DataColumn(label: Text('Type')),
                          DataColumn(label: Text('Scaling / Post-Processing')),
                        ],
                        rows: const <DataRow>[
                          DataRow(
                            cells: <DataCell>[
                              DataCell(Text('Input')),
                              DataCell(Text('0 · scan_input')),
                              DataCell(Text('[1, 256, 256, 3]')),
                              DataCell(Text('float32')),
                              DataCell(Text('RGB resized, pixel / 255.0 → [0.0, 1.0]')),
                            ],
                          ),
                          DataRow(
                            cells: <DataCell>[
                              DataCell(Text('Segmentation')),
                              DataCell(Text('0 · seg_out')),
                              DataCell(Text('[1, 256, 256, 1]')),
                              DataCell(Text('float32')),
                              DataCell(Text('Probability > 0.5 binary mask + tight bbox')),
                            ],
                          ),
                          DataRow(
                            cells: <DataCell>[
                              DataCell(Text('Classification')),
                              DataCell(Text('1 · cls_out')),
                              DataCell(Text('[1, 4]')),
                              DataCell(Text('float32')),
                              DataCell(Text('argmax across 4 verified class indices')),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Class Index Legend
              ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Classification Index Mapping (cls_out)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    ...TumorClass.values.map((tc) {
                      final tone = tc.semanticColor(c);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tone.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: tone.withValues(alpha: 0.55),
                                ),
                              ),
                              child: Text(
                                '${tc.index}',
                                style: TextStyle(
                                  color: tone,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    tc.label,
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                  Text(
                                    tc.isTumor
                                        ? tc.shortSummary
                                        : '${tc.shortSummary} Stray segmentation pixels are automatically suppressed (0.00% area).',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Built-in Operator Inventory
              ClinicalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Pure TFLITE_BUILTINS Operators (${NeuroGuardConstants.builtinOperators.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'No Select TF Ops (Flex delegate) or custom kernels are required. On Mobile & Desktop, execution runs via tflite_flutter (GPU / Metal / XNNPACK with CPU fallback). On Web, the exact same binary executes client-side through tflite_web (WebAssembly).',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: NeuroGuardConstants.builtinOperators
                          .map(
                            (op) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: c.surfaceSubtle,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: c.border),
                              ),
                              child: Text(
                                op,
                                style: TextStyle(
                                  color: c.textPrimary,
                                  fontSize: 11.5,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0E213C),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF1CC6D1).withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFD7F6F9),
          fontSize: 11.8,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
