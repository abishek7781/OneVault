import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/database_providers.dart';
import '../../providers/notification_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

const _reminderDayOptions = [7, 14, 30, 60, 90];

class RemindersSettingsScreen extends ConsumerStatefulWidget {
  const RemindersSettingsScreen({super.key});

  @override
  ConsumerState<RemindersSettingsScreen> createState() =>
      _RemindersSettingsScreenState();
}

class _RemindersSettingsScreenState
    extends ConsumerState<RemindersSettingsScreen> {
  bool? _notificationsEnabled;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final enabled = await ref
        .read(notificationServiceProvider)
        .areNotificationsEnabled();
    if (mounted) setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _pickReminderTime() async {
    final current = ref.read(reminderTimeProvider);
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked == null || !mounted) return;

    ref.read(reminderTimeProvider.notifier).state = picked;
    await ref.read(settingsServiceProvider).setReminderTime(picked);

    // Already-scheduled reminders don't retroactively pick up a new time —
    // rebuild every document's reminders against the new time.
    final documents = await ref.read(documentRepositoryProvider).getAll();
    await ref.read(notificationServiceProvider).rescheduleAll(documents, picked);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder time updated.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final defaultDays = ref.watch(defaultReminderDaysProvider);
    final reminderTime = ref.watch(reminderTimeProvider);
    final enabled = _notificationsEnabled;

    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              color: enabled == false
                  ? colors.warning.withValues(alpha: 0.10)
                  : null,
              borderColor: enabled == false
                  ? colors.warning.withValues(alpha: 0.3)
                  : null,
              child: Row(
                children: [
                  Icon(
                    enabled == false
                        ? Icons.notifications_off_outlined
                        : Icons.notifications_active_outlined,
                    color: enabled == false ? colors.warning : colors.success,
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(switch (enabled) {
                      true => 'Notifications are enabled for OneVault.',
                      false =>
                        'Notifications are disabled for OneVault. Enable them in your '
                            'device Settings to receive expiry reminders.',
                      null => 'Checking notification permission…',
                    }, style: AppTextStyles.secondary(colors.textPrimary)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.s4,
                bottom: AppSpacing.s8,
              ),
              child: Text(
                'REMINDER TIME',
                style: AppTextStyles.sectionHeading(colors.textSecondary),
              ),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  'Time of day',
                  style: AppTextStyles.body(colors.textPrimary),
                ),
                subtitle: Text(
                  'Reminders repeat daily at this time as a document '
                  'approaches its expiry date.',
                  style: AppTextStyles.secondary(colors.textSecondary),
                ),
                trailing: Text(
                  reminderTime.format(context),
                  style: AppTextStyles.body(colors.primary),
                ),
                onTap: _pickReminderTime,
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.s4,
                bottom: AppSpacing.s8,
              ),
              child: Text(
                'DEFAULT REMINDER',
                style: AppTextStyles.sectionHeading(colors.textSecondary),
              ),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < _reminderDayOptions.length; i++) ...[
                    if (i != 0)
                      Divider(
                        height: 1,
                        color: colors.border,
                        indent: 16,
                        endIndent: 16,
                      ),
                    ListTile(
                      title: Text(
                        '${_reminderDayOptions[i]} days before expiry',
                        style: AppTextStyles.body(colors.textPrimary),
                      ),
                      trailing: _reminderDayOptions[i] == defaultDays
                          ? Icon(Icons.check_circle, color: colors.primary)
                          : null,
                      onTap: () async {
                        final days = _reminderDayOptions[i];
                        ref.read(defaultReminderDaysProvider.notifier).state =
                            days;
                        await ref
                            .read(settingsServiceProvider)
                            .setDefaultReminderDays(days);
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              'New documents start with this reminder window; you can still '
              'change it per document.',
              style: AppTextStyles.secondary(colors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
