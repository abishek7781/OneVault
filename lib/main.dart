import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_shell.dart';
import 'features/lock/lock_screen.dart';
import 'providers/lock_providers.dart';
import 'services/notification_service.dart';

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
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: unlocked ? const HomeShell() : const LockScreen(),
    );
  }
}
