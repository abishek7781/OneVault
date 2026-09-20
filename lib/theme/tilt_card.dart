import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Wraps [child] in a pseudo-3D tilt effect combining two input sources:
///
/// - **Touch drag**: while a finger is down on the card, it tilts to
///   follow the finger's position — the direct, responsive interaction.
/// - **Device tilt**: when no finger is down, the card holds a gentler
///   ambient tilt driven by the phone's accelerometer, so it still reads
///   as a physical object sitting in the hand.
///
/// Releasing a drag animates smoothly from the drag angle back to
/// whatever the ambient (or flat, on devices with no sensor) angle is,
/// rather than snapping.
class TiltCard extends StatefulWidget {
  const TiltCard({super.key, required this.child, this.borderRadius});

  final Widget child;
  final BorderRadius? borderRadius;

  @override
  State<TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<TiltCard>
    with SingleTickerProviderStateMixin {
  static const _dragMaxDegrees = 16.0;
  static const _ambientMaxDegrees = 6.0;
  // Exponential-moving-average factor for smoothing the noisy raw
  // accelerometer stream into a steady ambient reading.
  static const _ambientSmoothing = 0.08;

  // Normalized -1..1 ambient tilt from the accelerometer, already
  // smoothed — read directly during a drag-release animation and by
  // build() whenever no finger is down.
  double _ambientX = 0;
  double _ambientY = 0;

  // Normalized -1..1 drag position, or null when no finger is down.
  Offset? _dragNormalized;

  late final AnimationController _releaseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  Animation<Offset>? _releaseAnimation;

  @override
  void initState() {
    super.initState();
    accelerometerEventStream(
      samplingPeriod: SensorInterval.uiInterval,
    ).listen(_onAccelerometerEvent, onError: (_) {});
  }

  void _onAccelerometerEvent(AccelerometerEvent event) {
    // Gravity is ~9.8 m/s^2; dividing by it turns "how far the phone is
    // tilted" into a roughly -1..1 range regardless of device.
    final targetX = (event.x / 9.8).clamp(-1.0, 1.0);
    final targetY = (event.y / 9.8).clamp(-1.0, 1.0);
    setState(() {
      _ambientX += (targetX - _ambientX) * _ambientSmoothing;
      _ambientY += (targetY - _ambientY) * _ambientSmoothing;
    });
  }

  @override
  void dispose() {
    _releaseController.dispose();
    super.dispose();
  }

  void _onPanDown(DragDownDetails details, Size size) {
    _releaseController.stop();
    setState(() => _dragNormalized = _normalize(details.localPosition, size));
  }

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    setState(() => _dragNormalized = _normalize(details.localPosition, size));
  }

  void _onPanEnd([DragEndDetails? details]) {
    final from = _dragNormalized ?? Offset.zero;
    setState(() => _dragNormalized = null);
    _releaseAnimation =
        Tween<Offset>(begin: from, end: Offset(_ambientX, _ambientY)).animate(
          CurvedAnimation(parent: _releaseController, curve: Curves.easeOut),
        );
    _releaseController.forward(from: 0);
  }

  Offset _normalize(Offset local, Size size) {
    final x = (local.dx / size.width) * 2 - 1;
    final y = (local.dy / size.height) * 2 - 1;
    return Offset(x.clamp(-1.0, 1.0), y.clamp(-1.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return AnimatedBuilder(
          animation: _releaseController,
          builder: (context, child) {
            final Offset normalized;
            final double maxDegrees;
            if (_dragNormalized != null) {
              normalized = _dragNormalized!;
              maxDegrees = _dragMaxDegrees;
            } else if (_releaseController.isAnimating) {
              normalized = _releaseAnimation!.value;
              maxDegrees = _dragMaxDegrees;
            } else {
              normalized = Offset(_ambientX, _ambientY);
              maxDegrees = _ambientMaxDegrees;
            }

            final rotateY = normalized.dx * maxDegrees * math.pi / 180;
            final rotateX = -normalized.dy * maxDegrees * math.pi / 180;

            return GestureDetector(
              onPanDown: (d) => _onPanDown(d, size),
              onPanUpdate: (d) => _onPanUpdate(d, size),
              onPanEnd: _onPanEnd,
              onPanCancel: _onPanEnd,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateX(rotateX)
                  ..rotateY(rotateY),
                child: ClipRRect(
                  borderRadius: widget.borderRadius ?? BorderRadius.zero,
                  child: Stack(
                    children: [
                      child!,
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(normalized.dx, normalized.dy),
                              radius: 1.1,
                              colors: [
                                Colors.white.withValues(alpha: 0.10),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.7],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          child: widget.child,
        );
      },
    );
  }
}
