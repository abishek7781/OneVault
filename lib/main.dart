import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_shell.dart';
import 'features/lock/lock_screen.dart';
import 'providers/lock_providers.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const ProviderScope(child: VeyraApp()));
}

class VeyraApp extends ConsumerWidget {
  const VeyraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = ref.watch(isUnlockedProvider);

    return MaterialApp(
      title: 'Veyra',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: unlocked ? const HomeShell() : const LockScreen(),
    );
  }
}
