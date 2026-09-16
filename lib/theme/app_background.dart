import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Shared gradient backdrop so glass cards (see glass_card.dart) have
/// something behind them to actually refract. Wrap a screen's Scaffold
/// `body` in this. Uses a fixed gradient (see [AppTheme.backgroundGradient])
/// rather than theme colors so the white text used on glass cards always
/// has enough contrast, in both light and dark system theme.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
      child: child,
    );
  }
}
