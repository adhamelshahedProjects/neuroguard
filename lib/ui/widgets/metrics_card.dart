import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../models/diagnosis_result.dart';
import 'clinical_card.dart';

/// Displays relative tumor area, active mask pixel count, bounding box geometry,
/// model input resolution, and inference latency.
class MetricsCard extends StatelessWidget {
  const MetricsCard({super.key, required this.result});

  final DiagnosisResult result;

  String _formatInt(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final remaining = s.length - i;
      buf.write(s[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buf.write(',');
      }
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final bbox = result.boundingBox;

    final tiles = <Widget>[
      _MetricTile(
        icon: Icons.pie_chart_outline_rounded,
        label: 'RELATIVE TUMOR AREA',
        value: '${result.relativeAreaPercent.toStringAsFixed(2)}%',
        subtitle:
            '${_formatInt(result.activeMaskPixels)} / ${_formatInt(NeuroGuardConstants.totalMaskPixels)} px',
        accent: result.hasDetectedRegion
            ? result.predictedClass.semanticColor(c)
            : c.noTumor,
      ),
      _MetricTile(
        icon: Icons.crop_free_rounded,
        label: 'BOUNDING BOX (256PX)',
        value: bbox != null ? bbox.sizeLabel : 'None',
        subtitle: bbox != null ? bbox.coordinatesLabel : 'No active region (> 0.5)',
        accent: c.accent,
      ),
      _MetricTile(
        icon: Icons.grid_on_rounded,
        label: 'INPUT RESOLUTION',
        value: '256 × 256',
        subtitle: 'RGB float32 · [0.0, 1.0]',
        accent: c.accent,
      ),
      _MetricTile(
        icon: Icons.speed_rounded,
        label: 'INFERENCE LATENCY',
        value: '${result.latencyMs} ms',
        subtitle: result.backendLabel,
        accent: c.accent,
      ),
    ];

    return ClinicalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Quantitative Metrics',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                'MASK > 0.5',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 10.2,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final singleColumn = constraints.maxWidth < 310;
              if (singleColumn) {
                return Column(
                  children: <Widget>[
                    for (int i = 0; i < tiles.length; i++) ...<Widget>[
                      tiles[i],
                      if (i < tiles.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                );
              }
              return Column(
                children: <Widget>[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(child: tiles[0]),
                        const SizedBox(width: 10),
                        Expanded(child: tiles[1]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(child: tiles[2]),
                        const SizedBox(width: 10),
                        Expanded(child: tiles[3]),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: c.textSecondary,
              fontSize: 11.5,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
