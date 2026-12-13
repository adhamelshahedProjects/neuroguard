import 'package:flutter/material.dart';

import '../../core/theme/clinical_theme.dart';
import '../../state/neuroguard_controller.dart';

/// Compact pill reflecting live TFLite engine initialization and active delegate.
class ModelStatusChip extends StatelessWidget {
  const ModelStatusChip({
    super.key,
    required this.status,
    required this.backendLabel,
    this.errorMessage,
    this.onRetry,
    this.compact = false,
  });

  final ModelStatus status;
  final String backendLabel;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;

    final Color dotColor;
    final String label;
    switch (status) {
      case ModelStatus.idle:
      case ModelStatus.loading:
        dotColor = c.accent;
        label = compact ? 'Loading AI' : 'Loading TFLite model…';
      case ModelStatus.ready:
        dotColor = c.noTumor;
        label = compact ? 'AI Ready' : 'Ready · $backendLabel';
      case ModelStatus.error:
        dotColor = c.glioma;
        label = compact ? 'Retry AI' : 'Engine Error · Tap to retry';
    }

    final pill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: dotColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: dotColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (status == ModelStatus.loading || status == ModelStatus.idle)
            SizedBox(
              width: 11,
              height: 11,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: dotColor,
              ),
            )
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: status == ModelStatus.error ? dotColor : c.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (status == ModelStatus.error) {
      return Tooltip(
        message: errorMessage ?? 'Tap to retry initializing the TFLite model.',
        child: InkWell(
          onTap: onRetry,
          borderRadius: BorderRadius.circular(999),
          child: pill,
        ),
      );
    }

    return Tooltip(
      message: status == ModelStatus.ready
          ? 'neuroguard_unified.tflite loaded on $backendLabel'
          : 'Preparing on-device TFLite inference runtime',
      child: pill,
    );
  }
}
