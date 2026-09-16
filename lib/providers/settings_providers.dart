import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/settings_service.dart';

final settingsServiceProvider = Provider<SettingsService>((ref) => SettingsService.instance);

/// Overridden at startup (see main.dart) with the persisted value, so
/// there's no light-then-dark flash on first paint.
final isDarkModeProvider = StateProvider<bool>((ref) => true);

/// Overridden at startup with the persisted value, if any.
final userNameProvider = StateProvider<String?>((ref) => null);
