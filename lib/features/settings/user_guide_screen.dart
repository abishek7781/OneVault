import 'package:flutter/material.dart';

import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/icon_badge.dart';

class _GuideSection {
  const _GuideSection({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color Function(OneVaultColors colors) accentColor;
  final String title;
  final String body;
}

final _sections = <_GuideSection>[
  _GuideSection(
    icon: Icons.dashboard_outlined,
    accentColor: (colors) => colors.primary,
    title: 'Dashboard',
    body:
        'A quick overview of your vault: what\'s expired, what\'s expiring '
        'soon, and how many documents you have in total. Tap the bell '
        '(top right) to see everything that needs attention, or "Add '
        'Document" to create a new one straight away.',
  ),
  _GuideSection(
    icon: Icons.folder_outlined,
    accentColor: (colors) => colors.primary,
    title: 'Documents',
    body:
        'Every document you\'ve added, in one list. Use the search icon to '
        'find one by name, the category chips to filter, and the ⋮ menu to '
        'sort by expiry date or name.',
  ),
  _GuideSection(
    icon: Icons.visibility_outlined,
    accentColor: (colors) => colors.primary,
    title: 'Viewing & editing',
    body:
        'Tapping a document opens a read-only view first. Tap the pencil '
        'icon (top right) to switch to editing — title, category, dates, '
        'notes, reminder window, and attachments can all be changed there, '
        'then saved with the ✓ in the top right.',
  ),
  _GuideSection(
    icon: Icons.attach_file,
    accentColor: (colors) => colors.primary,
    title: 'Attachments',
    body:
        'Attach as many files as you like to a document — scans, photos, '
        'PDFs. Tap any attachment to preview it: images render inline, and '
        'other file types (like PDFs) can be opened in your device\'s own '
        'viewer with "Open externally". Remove one with the × next to it '
        'while editing.',
  ),
  _GuideSection(
    icon: Icons.notifications_outlined,
    accentColor: (colors) => colors.warning,
    title: 'Reminders',
    body:
        'Set "Remind me" (days before expiry) on any document with an '
        'expiry date, and OneVault schedules a local notification for that '
        'date — no internet connection needed. Set a default reminder '
        'window and check notification permission status from Settings → '
        'Reminders.',
  ),
  _GuideSection(
    icon: Icons.lock_outline,
    accentColor: (colors) => colors.success,
    title: 'PIN & biometrics',
    body:
        'Your PIN protects the whole app — sensitive fields and every '
        'attached file are encrypted on this device. Turn biometric unlock '
        'on or off from Settings → Use Biometrics, and choose how quickly '
        'OneVault re-locks itself in the background from Settings → Auto '
        'Lock.',
  ),
  _GuideSection(
    icon: Icons.cloud_outlined,
    accentColor: (colors) => colors.primary,
    title: 'Backup & restore',
    body:
        'From Settings, create a backup protected by a passphrase you '
        'choose — nothing sensitive is ever stored unencrypted. Keep that '
        'passphrase safe: it can\'t be recovered if lost. Restore it on '
        'this or another device from the same screen.',
  ),
  _GuideSection(
    icon: Icons.palette_outlined,
    accentColor: (colors) => colors.primary,
    title: 'Appearance & text size',
    body:
        'Follow your device\'s System theme, or lock OneVault to Light or '
        'Dark from Settings → Theme — it applies everywhere immediately. '
        'Settings → Text size adjusts reading size across the whole app.',
  ),
  _GuideSection(
    icon: Icons.description_outlined,
    accentColor: (colors) => colors.primary,
    title: 'Defaults',
    body:
        'Set a default document category and reminder window from '
        'Settings → Preferences, so new documents start pre-filled — you '
        'can always change either one per document.',
  ),
];

/// A calm, scannable reference for every screen in the app — kept in sync
/// with what Settings/Dashboard/Documents can actually do, rather than
/// describing an older version of the UI.
class UserGuideScreen extends StatelessWidget {
  const UserGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('User Guide')),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.s16),
          itemCount: _sections.length + 1,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.s12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                child: Text(
                  'Everything you need to know to get the most out of '
                  'OneVault.',
                  style: AppTextStyles.secondary(colors.textSecondary),
                ),
              );
            }
            final section = _sections[index - 1];
            return AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBadge(
                    icon: section.icon,
                    color: section.accentColor(colors),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.title,
                          style: AppTextStyles.cardTitle(colors.textPrimary),
                        ),
                        const SizedBox(height: AppSpacing.s4),
                        Text(
                          section.body,
                          style: AppTextStyles.secondary(
                            colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
