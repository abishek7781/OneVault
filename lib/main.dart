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
  final themeMode = await settings.getThemeMode();
  final userName = await settings.getUserName();
  final platformBrightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
  final resolvedIsDark = switch (themeMode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system => platformBrightness == Brightness.dark,
  };

  runApp(
    ProviderScope(
      overrides: [
        themeModeProvider.overrideWith((ref) => themeMode),
        isDarkModeProvider.overrideWith((ref) => resolvedIsDark),
        userNameProvider.overrideWith((ref) => userName),
      ],
      child: const VeyraApp(),
    ),
  );
}

class VeyraApp extends ConsumerStatefulWidget {
  const VeyraApp({super.key});

  @override
  ConsumerState<VeyraApp> createState() => _VeyraAppState();
}

class _VeyraAppState extends ConsumerState<VeyraApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    // Only the legacy `isDarkModeProvider` (still consumed by screens not
    // yet migrated off glassmorphism) needs a manual nudge here —
    // `MaterialApp.themeMode: ThemeMode.system` already reacts to OS
    // appearance changes on its own.
    final mode = ref.read(themeModeProvider);
    if (mode != ThemeMode.system) return;
    final isDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    if (ref.read(isDarkModeProvider) != isDark) {
      ref.read(isDarkModeProvider.notifier).state = isDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = ref.watch(isUnlockedProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'OneVault',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: unlocked ? const HomeShell() : const LockScreen(),
    );
  }
}
