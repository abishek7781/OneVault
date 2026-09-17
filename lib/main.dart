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
  final userEmail = await settings.getUserEmail();
  final textScale = await settings.getTextScale();
  final biometricsEnabled = await settings.getBiometricsEnabled();
  final autoLockMinutes = await settings.getAutoLockMinutes();
  final defaultCategory = await settings.getDefaultCategory();
  final defaultReminderDays = await settings.getDefaultReminderDays();
  final reminderTime = await settings.getReminderTime();
  final language = await settings.getLanguage();
  final platformBrightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;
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
        userEmailProvider.overrideWith((ref) => userEmail),
        textScaleProvider.overrideWith((ref) => textScale),
        biometricsEnabledProvider.overrideWith((ref) => biometricsEnabled),
        autoLockMinutesProvider.overrideWith((ref) => autoLockMinutes),
        defaultCategoryProvider.overrideWith((ref) => defaultCategory),
        defaultReminderDaysProvider.overrideWith((ref) => defaultReminderDays),
        reminderTimeProvider.overrideWith((ref) => reminderTime),
        languageProvider.overrideWith((ref) => language),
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

class _VeyraAppState extends ConsumerState<VeyraApp>
    with WidgetsBindingObserver {
  DateTime? _backgroundedAt;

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
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    if (ref.read(isDarkModeProvider) != isDark) {
      ref.read(isDarkModeProvider.notifier).state = isDark;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!ref.read(isUnlockedProvider)) return;
    if (state == AppLifecycleState.paused) {
      _backgroundedAt = DateTime.now();
      return;
    }
    if (state != AppLifecycleState.resumed) return;

    final backgroundedAt = _backgroundedAt;
    _backgroundedAt = null;
    if (backgroundedAt == null) return;

    final autoLockMinutes = ref.read(autoLockMinutesProvider);
    final elapsed = DateTime.now().difference(backgroundedAt);
    final shouldLock =
        autoLockMinutes <= 0 || elapsed >= Duration(minutes: autoLockMinutes);
    if (!shouldLock) return;

    ref.read(appLockServiceProvider).hasPin().then((hasPin) {
      if (hasPin) ref.read(isUnlockedProvider.notifier).state = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = ref.watch(isUnlockedProvider);
    final themeMode = ref.watch(themeModeProvider);
    final textScale = ref.watch(textScaleProvider);

    return MaterialApp(
      title: 'OneVault',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(
              textScale.scaleFactor * mediaQuery.textScaler.scale(1),
            ),
          ),
          child: child!,
        );
      },
      home: unlocked ? const HomeShell() : const LockScreen(),
    );
  }
}
