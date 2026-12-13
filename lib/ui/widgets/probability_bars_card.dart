import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/theme/clinical_theme.dart';
import '../../models/diagnosis_result.dart';
import 'clinical_card.dart';

/// Displays all 4 `cls_out` probabilities ranked descending as animated horizontal bars.
class ProbabilityBarsCard extends StatelessWidget {
  const ProbabilityBarsCard({super.key, required this.result});

  final DiagnosisResult result;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final ranked = result.rankedProbabilities;

    return ClinicalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Class Probabilities',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                'RANKED · cls_out [1, 4]',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 10.2,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < ranked.length; i++) ...<Widget>[
            _ProbabilityRow(
              label: ranked[i].tumorClass.label,
              classIndex: ranked[i].tumorClass.index,
              probability: ranked[i].probability,
              color: ranked[i].tumorClass.semanticColor(c),
              isTop: ranked[i].tumorClass == result.predictedClass,
            ),
            if (i < ranked.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _ProbabilityRow extends StatelessWidget {
  const _ProbabilityRow({
    required this.label,
    required this.classIndex,
    required this.probability,
    required this.color,
    required this.isTop,
  });

  final String label;
  final int classIndex;
  final double probability;
  final Color color;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final clamped = probability.clamp(0.0, 1.0);
    final pct = clamped * 100.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: isTop ? color : color.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isTop ? c.textPrimary : c.textSecondary,
                fontSize: 13.5,
                fontWeight: isTop ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '[$classIndex]',
              style: TextStyle(
                color: c.textMuted,
                fontSize: 11,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            Text(
              '${pct.toStringAsFixed(2)}%',
              style: TextStyle(
                color: isTop ? color : c.textSecondary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: isTop ? 9 : 7,
            color: c.surfaceSubtle,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: clamped),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return FractionallySizedBox(
                  widthFactor: value,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isTop ? color : color.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
