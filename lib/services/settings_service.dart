import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// App-level preferences: display name and theme mode. Not
/// security-sensitive, but reuses `flutter_secure_storage` (already a
/// proven dependency in this app) rather than adding a new plugin
/// (e.g. shared_preferences) just for a couple of small values.
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _nameKey = 'veyra.user_name';
  static const _darkModeKey = 'veyra.dark_mode';
  static const _themeModeKey = 'veyra.theme_mode';
  static const _secureStorage = FlutterSecureStorage();

  Future<String?> getUserName() => _secureStorage.read(key: _nameKey);

  Future<void> setUserName(String name) => _secureStorage.write(key: _nameKey, value: name);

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
    if (legacy != null) return legacy == 'light' ? ThemeMode.light : ThemeMode.dark;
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
}
