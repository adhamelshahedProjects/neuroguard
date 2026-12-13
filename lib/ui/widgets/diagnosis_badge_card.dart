import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/diagnosis_result.dart';
import 'clinical_card.dart';

/// Color-coded primary diagnosis badge card (emerald green for No Tumor,
/// coral/amber for detected tumor classes).
class DiagnosisBadgeCard extends StatelessWidget {
  const DiagnosisBadgeCard({super.key, required this.result});

  final DiagnosisResult result;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final tc = result.predictedClass;
    final tone = tc.semanticColor(c);
    final isTumor = tc.isTumor;

    return ClinicalCard(
      backgroundColor: tone.withValues(alpha: context.isDarkMode ? 0.11 : 0.07),
      borderColor: tone.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      isTumor
                          ? Icons.warning_amber_rounded
                          : Icons.verified_outlined,
                      size: 14,
                      color: tone,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isTumor ? 'PRIMARY FINDING' : 'NEGATIVE SCREENING',
                      style: TextStyle(
                        color: tone,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'Class #${tc.index}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      tc.label,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontSize: 28,
                            height: 1.1,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      result.hasDetectedRegion
                          ? tc.shortSummary
                          : NeuroGuardConstants.noTumorRegionLabel,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: tone,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      '${result.topConfidencePercent.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'CONFIDENCE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Icon(Icons.schedule_outlined, size: 13.5, color: c.textMuted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  DateFormatters.clinicalTimestamp(result.analyzedAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.8,
                      ),
                ),
              ),
              if (!result.hasDetectedRegion)
                Text(
                  'Mask suppressed (0.00%)',
                  style: TextStyle(
                    color: tone,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
