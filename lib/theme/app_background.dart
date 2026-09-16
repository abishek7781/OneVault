import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'glass_theme.dart';

/// Shared gradient backdrop so glass cards (see glass_card.dart) have
/// something behind them to actually refract. Wrap a screen's Scaffold
/// `body` in this. Uses [GlassColors.gradient] (fixed per dark/light
/// Settings choice, not system theme — see glass_theme.dart) so the text
/// on glass cards always has enough contrast.
class AppBackground extends ConsumerWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: colors.gradient),
      child: child,
    );
  }
}
