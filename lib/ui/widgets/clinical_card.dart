import 'package:flutter/material.dart';

import '../../core/theme/clinical_theme.dart';

/// Consistent hairline-bordered surface container used across NeuroGuard panels.
class ClinicalCard extends StatelessWidget {
  const ClinicalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderColor,
    this.backgroundColor,
    this.borderRadius = 14,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? c.border),
        boxShadow: context.isDarkMode
            ? const <BoxShadow>[]
            : <BoxShadow>[
                BoxShadow(
                  color: c.navy.withValues(alpha: 0.045),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: child,
    );
  }
}
