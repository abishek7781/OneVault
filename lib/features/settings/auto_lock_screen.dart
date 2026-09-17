import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

const _autoLockOptions = <int, String>{
  0: 'Immediately',
  1: 'After 1 minute',
  5: 'After 5 minutes',
  15: 'After 15 minutes',
};

/// How long OneVault may sit backgrounded before it's automatically
/// re-locked — enforced by `VeyraApp.didChangeAppLifecycleState` in
/// main.dart, which is the app's one lock-lifecycle observer (this screen
/// only changes the threshold it checks against).
class AutoLockScreen extends ConsumerWidget {
  const AutoLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final selected = ref.watch(autoLockMinutesProvider);
    final entries = _autoLockOptions.entries.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Auto Lock')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i != 0)
                      Divider(
                        height: 1,
                        color: colors.border,
                        indent: 16,
                        endIndent: 16,
                      ),
                    ListTile(
                      title: Text(
                        entries[i].value,
                        style: AppTextStyles.body(colors.textPrimary),
                      ),
                      trailing: entries[i].key == selected
                          ? Icon(Icons.check_circle, color: colors.primary)
                          : null,
                      onTap: () async {
                        final minutes = entries[i].key;
                        ref.read(autoLockMinutesProvider.notifier).state =
                            minutes;
                        await ref
                            .read(settingsServiceProvider)
                            .setAutoLockMinutes(minutes);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
