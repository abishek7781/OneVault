import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'glass_theme.dart';

/// A frosted-glass card: blurred, semi-transparent, with a soft light
/// border and a depth shadow. Meant to sit over [AppBackground].
///
/// Colors come from [glassColorsProvider] (fixed per dark/light Settings
/// choice, not system theme) so contrast holds regardless of OS setting.
class GlassCard extends ConsumerWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    final radius = BorderRadius.circular(borderRadius);

    // The shadow lives on this outer, unclipped box — ClipRRect below would
    // otherwise cut off the blur that needs to extend past the card's edge.
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(color: colors.shadow, blurRadius: 24, offset: const Offset(0, 12)),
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
              border: Border.all(color: colors.cardBorder, width: 1),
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
