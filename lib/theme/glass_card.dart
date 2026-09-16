import 'dart:ui';

import 'package:flutter/material.dart';

/// A frosted-glass card: blurred, semi-transparent, with a soft light
/// border and a dark depth shadow. Meant to sit over [AppBackground].
///
/// Uses a fixed white tint (not theme-derived) so the white text used
/// throughout glassmorphic screens stays legible in both light and dark
/// system theme — see AppBackground's doc comment for why.
class GlassCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    // The shadow lives on this outer, unclipped box — ClipRRect below would
    // otherwise cut off the blur that needs to extend past the card's edge.
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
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
              color: Colors.white.withValues(alpha: 0.14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1,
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
