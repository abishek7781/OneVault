import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/database.dart';
import '../models/text_scale_option.dart';
import '../services/settings_service.dart';
import '../services/store_service.dart';

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => SettingsService.instance,
);

final storeServiceProvider = Provider<StoreService>(
  (ref) => StoreService.instance,
);

/// Real app version/build number, read from platform metadata — never
/// hardcoded (see the About screen).
final packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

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

/// Overridden at startup with the persisted value, if any.
final userEmailProvider = StateProvider<String?>((ref) => null);

/// App-wide text scale (Small/Default/Large), applied via `MediaQuery` in
/// main.dart so it affects every screen, not just Settings. Overridden at
/// startup with the persisted value.
final textScaleProvider = StateProvider<TextScaleOption>(
  (ref) => TextScaleOption.standard,
);

/// Whether the lock screen should offer/auto-trigger biometric unlock.
/// Overridden at startup with the persisted value.
final biometricsEnabledProvider = StateProvider<bool>((ref) => true);

/// Minutes the app may sit backgrounded before auto-locking; 0 =
/// immediately. Overridden at startup with the persisted value.
final autoLockMinutesProvider = StateProvider<int>((ref) => 0);

/// Category pre-selected when creating a new document; null = "None".
/// Overridden at startup with the persisted value.
final defaultCategoryProvider = StateProvider<DocumentCategory?>((ref) => null);

/// Reminder window (days before expiry) pre-filled for a new document.
/// Overridden at startup with the persisted value.
final defaultReminderDaysProvider = StateProvider<int>((ref) => 30);

/// ISO 639-1 language code. Only "en" is meaningfully supported today —
/// see DECISIONS.md. Overridden at startup with the persisted value.
final languageProvider = StateProvider<String>((ref) => 'en');

/// Local time of day reminders are delivered at. Overridden at startup
/// with the persisted value.
final reminderTimeProvider = StateProvider<TimeOfDay>(
  (ref) => const TimeOfDay(hour: 9, minute: 0),
);
