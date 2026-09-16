import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/settings_service.dart';

final settingsServiceProvider = Provider<SettingsService>((ref) => SettingsService.instance);

/// The user's chosen appearance (System/Light/Dark), driving
/// `MaterialApp.themeMode`. Overridden at startup (see main.dart) with the
/// persisted value, so there's no light-then-dark flash on first paint.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

/// A resolved light/dark bool, kept for the handful of screens still on
/// the pre-redesign glassmorphic palette (`glassColorsProvider`), which
/// predates real "follow system" support and only understands two states.
/// Overridden at startup with the resolved value, and kept in sync with
/// [themeModeProvider] + live OS appearance changes by `VeyraApp` (see
/// main.dart) — this provider goes away once every screen has moved to
/// the new [OneVaultColors]-based design system.
final isDarkModeProvider = StateProvider<bool>((ref) => true);

/// Overridden at startup with the persisted value, if any.
final userNameProvider = StateProvider<String?>((ref) => null);
