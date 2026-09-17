import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/database.dart';
import '../models/text_scale_option.dart';

/// App-level preferences — display name/email, theme, text scale,
/// security, and document defaults. Not all of this is security-sensitive,
/// but it all reuses `flutter_secure_storage` (already a proven dependency
/// in this app) rather than adding a new plugin (e.g. shared_preferences)
/// just to split "sensitive" from "ordinary" preferences.
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _nameKey = 'veyra.user_name';
  static const _emailKey = 'veyra.user_email';
  static const _darkModeKey = 'veyra.dark_mode';
  static const _themeModeKey = 'veyra.theme_mode';
  static const _textScaleKey = 'veyra.text_scale';
  static const _biometricsEnabledKey = 'veyra.biometrics_enabled';
  static const _autoLockMinutesKey = 'veyra.auto_lock_minutes';
  static const _defaultCategoryKey = 'veyra.default_category';
  static const _defaultReminderDaysKey = 'veyra.default_reminder_days';
  static const _reminderTimeKey = 'veyra.reminder_time';
  static const _languageKey = 'veyra.language';
  static const _secureStorage = FlutterSecureStorage();

  Future<String?> getUserName() => _secureStorage.read(key: _nameKey);

  Future<void> setUserName(String name) =>
      _secureStorage.write(key: _nameKey, value: name);

  Future<String?> getUserEmail() => _secureStorage.read(key: _emailKey);

  Future<void> setUserEmail(String email) =>
      _secureStorage.write(key: _emailKey, value: email);

  /// Defaults to following the OS appearance when no preference has been
  /// saved yet. If an explicit choice was saved under the old bool
  /// dark/light key (before "System" existed as an option), that choice is
  /// carried forward once rather than silently reset.
  Future<ThemeMode> getThemeMode() async {
    final stored = await _secureStorage.read(key: _themeModeKey);
    switch (stored) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
    }
    final legacy = await _secureStorage.read(key: _darkModeKey);
    if (legacy != null) {
      return legacy == 'light' ? ThemeMode.light : ThemeMode.dark;
    }
    return ThemeMode.system;
  }

  Future<void> setThemeMode(ThemeMode mode) => _secureStorage.write(
    key: _themeModeKey,
    value: switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    },
  );

  Future<TextScaleOption> getTextScale() async {
    final stored = await _secureStorage.read(key: _textScaleKey);
    return TextScaleOption.fromStorageValue(stored);
  }

  Future<void> setTextScale(TextScaleOption option) =>
      _secureStorage.write(key: _textScaleKey, value: option.storageValue);

  /// Whether the lock screen should offer/auto-trigger a biometric prompt
  /// when the device supports it. Defaults to on; this is a user opt-out
  /// layered on top of `AppLockService.canUseBiometrics()`'s device-level
  /// capability check, not a replacement for it.
  Future<bool> getBiometricsEnabled() async {
    final stored = await _secureStorage.read(key: _biometricsEnabledKey);
    return stored != 'false';
  }

  Future<void> setBiometricsEnabled(bool enabled) => _secureStorage.write(
    key: _biometricsEnabledKey,
    value: enabled ? 'true' : 'false',
  );

  /// Minutes the app may sit backgrounded before it's automatically
  /// re-locked. 0 means "immediately" (locked as soon as the app is
  /// backgrounded, not just after it's reopened). Defaults to 0.
  Future<int> getAutoLockMinutes() async {
    final stored = await _secureStorage.read(key: _autoLockMinutesKey);
    return int.tryParse(stored ?? '') ?? 0;
  }

  Future<void> setAutoLockMinutes(int minutes) =>
      _secureStorage.write(key: _autoLockMinutesKey, value: '$minutes');

  /// The category pre-selected when creating a new document. `null` means
  /// "None" — the form falls back to its own default.
  Future<DocumentCategory?> getDefaultCategory() async {
    final stored = await _secureStorage.read(key: _defaultCategoryKey);
    if (stored == null) return null;
    for (final category in DocumentCategory.values) {
      if (category.name == stored) return category;
    }
    return null;
  }

  Future<void> setDefaultCategory(DocumentCategory? category) =>
      category == null
      ? _secureStorage.delete(key: _defaultCategoryKey)
      : _secureStorage.write(key: _defaultCategoryKey, value: category.name);

  Future<int> getDefaultReminderDays() async {
    final stored = await _secureStorage.read(key: _defaultReminderDaysKey);
    return int.tryParse(stored ?? '') ?? 30;
  }

  Future<void> setDefaultReminderDays(int days) =>
      _secureStorage.write(key: _defaultReminderDaysKey, value: '$days');

  /// Local time of day reminders are delivered at. Defaults to 9:00 AM.
  Future<TimeOfDay> getReminderTime() async {
    final stored = await _secureStorage.read(key: _reminderTimeKey);
    final parts = stored?.split(':');
    if (parts != null && parts.length == 2) {
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour != null && minute != null) {
        return TimeOfDay(hour: hour, minute: minute);
      }
    }
    return const TimeOfDay(hour: 9, minute: 0);
  }

  Future<void> setReminderTime(TimeOfDay time) => _secureStorage.write(
    key: _reminderTimeKey,
    value: '${time.hour}:${time.minute}',
  );

  /// Only "en" is meaningfully supported today — see DECISIONS.md. Stored
  /// so the preference survives once real localization is added.
  Future<String> getLanguage() async =>
      await _secureStorage.read(key: _languageKey) ?? 'en';

  Future<void> setLanguage(String languageCode) =>
      _secureStorage.write(key: _languageKey, value: languageCode);
}
