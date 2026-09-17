import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';

/// The app's one card surface: solid background, a subtle 1px border,
/// no shadow by default — no blur, no translucency. Pass [onTap] to make
/// it tappable with a native ink response.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
    this.onTap,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Overrides the default neutral [OneVaultColors.surface] fill — e.g. a
  /// soft tint of a status color.
  final Color? color;

  /// Overrides the default neutral [OneVaultColors.border] — pass a
  /// stronger tint of [color] to match a colored fill.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: color ?? colors.surface,
      borderRadius: AppRadius.lgRadius,
      child: InkWell(
        borderRadius: AppRadius.lgRadius,
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgRadius,
            border: Border.all(color: borderColor ?? colors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}
