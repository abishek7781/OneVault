import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_providers.dart';

/// The fixed color set a glassmorphic screen paints with, chosen by the
/// user's explicit dark/light Settings toggle (not system theme — see
/// DECISIONS.md for why glassmorphic screens use fixed, not
/// system-adaptive, colors).
class GlassColors {
  const GlassColors({
    required this.text,
    required this.textMuted,
    required this.gradient,
    required this.cardFill,
    required this.cardBorder,
    required this.shadow,
  });

  final Color text;
  final Color textMuted;
  final Gradient gradient;
  final Color cardFill;
  final Color cardBorder;
  final Color shadow;

  static const dark = GlassColors(
    text: Colors.white,
    textMuted: Color(0xCCFFFFFF),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF14233A), Color(0xFF2A4B7C), Color(0xFF3D6B9E)],
    ),
    cardFill: Color(0x24FFFFFF),
    cardBorder: Color(0x47FFFFFF),
    shadow: Color(0x40000000),
  );

  static const light = GlassColors(
    text: Color(0xFF16243A),
    textMuted: Color(0x9916243A),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFE3EDF9), Color(0xFFCBE0F5), Color(0xFFAECBEA)],
    ),
    cardFill: Color(0xB3FFFFFF),
    cardBorder: Color(0x80FFFFFF),
    shadow: Color(0x1F1B2A41),
  );
}

final glassColorsProvider = Provider<GlassColors>((ref) {
  return ref.watch(isDarkModeProvider) ? GlassColors.dark : GlassColors.light;
});
