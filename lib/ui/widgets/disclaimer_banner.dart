import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';

/// Persistent, non-intrusive clinical footer displayed across every destination.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 24,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: c.warningBg,
        border: Border(top: BorderSide(color: c.warningBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.verified_user_outlined,
            size: 15,
            color: c.accent,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              NeuroGuardConstants.medicalDisclaimer,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: c.warningText,
                    fontSize: compact ? 11.2 : 12.0,
                    height: 1.3,
                  ),
              textAlign: compact ? TextAlign.start : TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
