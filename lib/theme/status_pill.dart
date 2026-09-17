import 'package:flutter/material.dart';

import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// A small filled pill for a short status label ("1 day left", "Valid") —
/// a soft tint of [color], not a saturated block, per the "restrained,
/// not overly colorful" rule.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: AppRadius.pillRadius,
      ),
      child: Text(
        label,
        style: AppTextStyles.caption(
          color,
        ).copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
