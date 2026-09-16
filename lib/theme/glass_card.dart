import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'glass_theme.dart';

/// A frosted-glass card: blurred, semi-transparent, with a soft light
/// border and a depth shadow. Meant to sit over [AppBackground].
///
/// Colors come from [glassColorsProvider] (fixed per dark/light Settings
/// choice, not system theme) so contrast holds regardless of OS setting.
///
/// Pass [glowColor] to tint the border and shadow with a color (e.g. a
/// status color) instead of the neutral default — a soft colored glow
/// rather than flat monochrome glass, used on stat cards and other
/// accents that should read as "colorful" against the dark/light backdrop.
class GlassCard extends ConsumerWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.glowColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? glowColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    final radius = BorderRadius.circular(borderRadius);
    final glow = glowColor;

    // The shadow lives on this outer, unclipped box — ClipRRect below would
    // otherwise cut off the blur that needs to extend past the card's edge.
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: glow != null ? glow.withValues(alpha: 0.35) : colors.shadow,
            blurRadius: glow != null ? 28 : 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: colors.cardFill,
              border: Border.all(
                color: glow != null ? glow.withValues(alpha: 0.45) : colors.cardBorder,
                width: glow != null ? 1.4 : 1,
              ),
            ),
            // Innermost, directly wrapping `child` — gives descendants
            // (e.g. ListTile) a Material to paint ink splashes on with no
            // colored box in between, which would otherwise hide them.
            child: Material(
              type: MaterialType.transparency,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
