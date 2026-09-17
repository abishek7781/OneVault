import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_theme.dart';
import '../../theme/icon_badge.dart';

class _GuideSection {
  const _GuideSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

const _sections = [
  _GuideSection(
    icon: Icons.dashboard_outlined,
    title: 'Dashboard',
    body:
        'A quick overview of your vault: what\'s expired, what\'s expiring soon, '
        'and how many documents you have in total. Tap the bell (top right) to see '
        'a list of everything that needs attention.',
  ),
  _GuideSection(
    icon: Icons.folder_outlined,
    title: 'Documents',
    body:
        'Every document you\'ve added, in one list. Tap "Add document" to create '
        'one, or tap any document to view its details.',
  ),
  _GuideSection(
    icon: Icons.visibility_outlined,
    title: 'Viewing & editing',
    body:
        'Tapping a document opens a read-only view first. Tap the pencil icon '
        '(top right) to switch to editing — title, category, dates, notes, '
        'reminder window, and attachments can all be changed there.',
  ),
  _GuideSection(
    icon: Icons.attach_file,
    title: 'Attachments',
    body:
        'Attach as many files as you like to a document — scans, photos, PDFs. '
        'Tap any attachment to preview it (images render inline). Remove one with '
        'the × next to it while editing.',
  ),
  _GuideSection(
    icon: Icons.notifications_outlined,
    title: 'Reminders',
    body:
        'Set "remind me" (days before expiry) on any document with an expiry '
        'date, and OneVault will schedule a local notification for that date — no '
        'internet connection needed.',
  ),
  _GuideSection(
    icon: Icons.lock_outline,
    title: 'Security',
    body:
        'Your PIN protects the whole app. Sensitive fields (document numbers, '
        'notes) and every attached file are encrypted on this device. Biometric '
        'unlock is offered automatically where your device supports it.',
  ),
  _GuideSection(
    icon: Icons.backup_outlined,
    title: 'Backup & restore',
    body:
        'From Settings, create a backup protected by a passphrase you choose — '
        'nothing sensitive is ever stored unencrypted. Keep that passphrase safe: '
        'it can\'t be recovered if lost. Restore it on this or another device from '
        'the same screen.',
  ),
  _GuideSection(
    icon: Icons.palette_outlined,
    title: 'Appearance',
    body:
        'Switch between light and dark from Settings — it applies everywhere '
        'immediately.',
  ),
];

class UserGuideScreen extends ConsumerWidget {
  const UserGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('User Guide'),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
      ),
      body: AppBackground(
        child: SafeArea(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _sections.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final section = _sections[index];
              return GlassCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(icon: section.icon, color: colors.text),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            section.title,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            section.body,
                            style: TextStyle(
                              color: colors.textMuted,
                              height: 1.4,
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
      ),
    );
  }
}
