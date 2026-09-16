import 'package:flutter/material.dart';

/// OneVault's non-glassmorphic color system: solid, lightly-tinted
/// surfaces rather than translucent/blurred panels. Registered on
/// [ThemeData.extensions] (see `app_theme.dart`), so it's resolved through
/// the same light/dark/system machinery as every other Material color —
/// no separate Riverpod provider needed, and it updates automatically if
/// the OS appearance changes while the app is running.
///
/// Access via `Theme.of(context).colors` (see the `BuildContext` extension
/// below).
class OneVaultColors extends ThemeExtension<OneVaultColors> {
  const OneVaultColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.warning,
    required this.error,
    required this.disabled,
    required this.shadow,
  });

  /// The screen backdrop — a soft neutral in light mode, a deep
  /// charcoal/navy in dark mode. Intentionally not pure black: see the
  /// design brief for why ("deep charcoal/navy", not an inverted light
  /// theme).
  final Color background;

  /// The base surface for cards, list rows, and sheets.
  final Color surface;

  /// A very slightly lighter/darker surface for elements that should read
  /// as "above" [surface] without a heavy shadow (e.g. an active input, a
  /// hero card).
  final Color surfaceElevated;

  /// Subtle 1px hairline border used instead of a shadow in most places.
  final Color border;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// The single restrained blue accent used for primary actions, the
  /// active nav item, and links.
  final Color primary;

  /// Text/icon color for content painted directly on [primary].
  final Color onPrimary;

  final Color success;
  final Color warning;
  final Color error;
  final Color disabled;

  /// A single subtle shadow color — used sparingly, at low opacity, per
  /// the "no heavy floating shadows" rule.
  final Color shadow;

  static const light = OneVaultColors(
    background: Color(0xFFF4F6F9),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    border: Color(0xFFE3E7EE),
    textPrimary: Color(0xFF16213A),
    textSecondary: Color(0xFF5B6472),
    textTertiary: Color(0xFF8A93A3),
    primary: Color(0xFF2A4B7C),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF1F9D55),
    warning: Color(0xFFB8860B),
    error: Color(0xFFC0392B),
    disabled: Color(0xFFB0B6C0),
    shadow: Color(0x14101828),
  );

  static const dark = OneVaultColors(
    background: Color(0xFF0E121B),
    surface: Color(0xFF171C28),
    surfaceElevated: Color(0xFF1E2434),
    border: Color(0xFF2B3245),
    textPrimary: Color(0xFFF2F4F8),
    textSecondary: Color(0xFFA9B1C2),
    textTertiary: Color(0xFF6E7688),
    primary: Color(0xFF7098E0),
    onPrimary: Color(0xFF0E121B),
    success: Color(0xFF34C77B),
    warning: Color(0xFFD9A441),
    error: Color(0xFFE0685C),
    disabled: Color(0xFF4A5266),
    shadow: Color(0x40000000),
  );

  @override
  OneVaultColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? primary,
    Color? onPrimary,
    Color? success,
    Color? warning,
    Color? error,
    Color? disabled,
    Color? shadow,
  }) {
    return OneVaultColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      disabled: disabled ?? this.disabled,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  OneVaultColors lerp(ThemeExtension<OneVaultColors>? other, double t) {
    if (other is! OneVaultColors) return this;
    return OneVaultColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension OneVaultColorsContext on BuildContext {
  OneVaultColors get colors => Theme.of(this).extension<OneVaultColors>()!;
}
