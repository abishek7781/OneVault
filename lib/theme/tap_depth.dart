import 'package:flutter/material.dart';

/// Wraps [child] with a subtle press-down scale for a tactile "lifted
/// card" feel — the depth-effect stand-in for literal 3D rendering (see
/// DECISIONS.md for why this project uses transforms/shadows instead of a
/// 3D rendering package).
class TapDepth extends StatefulWidget {
  const TapDepth({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<TapDepth> createState() => _TapDepthState();
}

class _TapDepthState extends State<TapDepth> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
