import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'user_guide_screen.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final info = ref.watch(packageInfoProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      'Version',
                      style: AppTextStyles.body(colors.textPrimary),
                    ),
                    trailing: Text(
                      info == null ? '…' : info.version,
                      style: AppTextStyles.secondary(colors.textSecondary),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  ListTile(
                    title: Text(
                      'Build',
                      style: AppTextStyles.body(colors.textPrimary),
                    ),
                    trailing: Text(
                      info == null ? '…' : info.buildNumber,
                      style: AppTextStyles.secondary(colors.textSecondary),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  ListTile(
                    title: Text(
                      'Developed by',
                      style: AppTextStyles.body(colors.textPrimary),
                    ),
                    trailing: Text(
                      'Abi',
                      style: AppTextStyles.secondary(colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      'User guide',
                      style: AppTextStyles.body(colors.textPrimary),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colors.textTertiary,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const UserGuideScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  ListTile(
                    title: Text(
                      'Licenses',
                      style: AppTextStyles.body(colors.textPrimary),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colors.textTertiary,
                    ),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'OneVault',
                      applicationVersion: info?.version,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(
              'OneVault stores everything on this device only — documents, '
              'attachments, and settings are AES-256 encrypted at rest and '
              'never leave your device except through an explicit backup '
              'you create yourself.',
              style: AppTextStyles.secondary(colors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
