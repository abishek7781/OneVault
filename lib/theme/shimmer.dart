import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';

/// Wraps [child] with a moving diagonal highlight sweep — the standard
/// "shimmer" effect for skeleton loading placeholders. Compose it around a
/// tree of [SkeletonBox]es built from the real screen's layout, rather
/// than reaching for a spinner, so the loading state already looks like
/// the content about to appear.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = colors.border.withValues(alpha: 0.55);
    final highlight = colors.textTertiary.withValues(alpha: 0.35);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            // Slide a bright band across the whole skeleton left-to-right;
            // the -1..2 range keeps the band fully off-screen at both
            // ends of the loop instead of popping in/out abruptly.
            final t = _controller.value * 3 - 1;
            return LinearGradient(
              begin: Alignment(-1 - t, -0.3),
              end: Alignment(1 - t, 0.3),
              colors: [base, highlight, base],
              stops: const [0.35, 0.5, 0.65],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// A single skeleton placeholder block — a solid rounded rect standing in
/// for text, an icon, or an image while real content loads.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
  });

  const SkeletonBox.circle({super.key, required double size})
    : width = size,
      height = size,
      borderRadius = null,
      shape = BoxShape.circle;

  final double? width;
  final double height;
  final BorderRadius? borderRadius;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.textTertiary.withValues(alpha: 0.18),
        shape: shape,
        borderRadius: shape == BoxShape.circle
            ? null
            : (borderRadius ?? AppRadius.smRadius),
      ),
    );
  }
}
