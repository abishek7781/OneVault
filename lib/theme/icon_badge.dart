import 'package:flutter/material.dart';

/// A small circular tinted icon container — the recurring "badge" motif
/// used across glass screens (greeting card, document tiles, settings
/// rows) for a bit more visual hierarchy than a bare icon.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.18),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}
