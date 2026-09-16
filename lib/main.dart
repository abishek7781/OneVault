import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_shell.dart';
import 'features/lock/lock_screen.dart';
import 'providers/lock_providers.dart';
import 'providers/settings_providers.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();

  final settings = SettingsService.instance;
  final isDarkMode = await settings.isDarkMode();
  final userName = await settings.getUserName();

  runApp(
    ProviderScope(
      overrides: [
        isDarkModeProvider.overrideWith((ref) => isDarkMode),
        userNameProvider.overrideWith((ref) => userName),
      ],
      child: const VeyraApp(),
    ),
  );
}

class VeyraApp extends ConsumerWidget {
  const VeyraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = ref.watch(isUnlockedProvider);
    final isDarkMode = ref.watch(isDarkModeProvider);

    return MaterialApp(
      title: 'Veyra',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Follows the user's explicit Settings toggle, not system theme — see
      // DECISIONS.md for why the glassmorphic screens use a fixed palette
      // driven by the same toggle rather than ThemeMode.system.
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: unlocked ? const HomeShell() : const LockScreen(),
    );
  }
}
