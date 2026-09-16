import 'package:flutter/material.dart';

/// Veyra's shared design tokens: the color seed, light/dark themes, and the
/// one semantic status color that sits outside the generated palette.
class AppTheme {
  AppTheme._();

  /// A deep, trustworthy blue — deliberately closer to "bank vault" than
  /// "consumer app" for a tool that holds sensitive documents.
  static const seedColor = Color(0xFF2A4B7C);

  /// Used for "expiring soon" status, since Material's generated color
  /// scheme doesn't include a warning/amber tone by default.
  static const warningColor = Color(0xFFB8860B);

  /// Fixed (not light/dark-adaptive) gradient for glassmorphic screens.
  /// Deliberately not derived from [ColorScheme]: Material 3 swaps which
  /// tone is "light" vs "dark" between light/dark mode (e.g. `primary` is
  /// a light tone in dark mode), which would make the white text used on
  /// glass cards unreadable in some combinations. Glassmorphic screens use
  /// this fixed backdrop in both system themes instead.
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF14233A),
      Color(0xFF2A4B7C),
      Color(0xFF3D6B9E),
    ],
  );

  static ThemeData light() => ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seedColor),
        useMaterial3: true,
      );

  static ThemeData dark() => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      );
}
