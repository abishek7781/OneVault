import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// App-level preferences: display name and dark/light mode. Not
/// security-sensitive, but reuses `flutter_secure_storage` (already a
/// proven dependency in this app) rather than adding a new plugin
/// (e.g. shared_preferences) just for two small values.
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _nameKey = 'veyra.user_name';
  static const _darkModeKey = 'veyra.dark_mode';
  static const _secureStorage = FlutterSecureStorage();

  Future<String?> getUserName() => _secureStorage.read(key: _nameKey);

  Future<void> setUserName(String name) => _secureStorage.write(key: _nameKey, value: name);

  /// Defaults to dark mode (the app's original glassmorphism look) when
  /// no preference has been saved yet.
  Future<bool> isDarkMode() async {
    final stored = await _secureStorage.read(key: _darkModeKey);
    return stored != 'light';
  }

  Future<void> setDarkMode(bool isDark) =>
      _secureStorage.write(key: _darkModeKey, value: isDark ? 'dark' : 'light');
}
