import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// OneVault's UI text is only written in English today — there's no
/// localization architecture (ARB files, `AppLocalizations`, etc.) yet.
/// This screen is honest about that rather than pretending a language
/// switch would translate anything: it persists the preference (so a real
/// localization pass can read it later) but only offers English.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final language = ref.watch(languageProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Language')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  'English',
                  style: AppTextStyles.body(colors.textPrimary),
                ),
                trailing: language == 'en'
                    ? Icon(Icons.check_circle, color: colors.primary)
                    : null,
                onTap: () async {
                  ref.read(languageProvider.notifier).state = 'en';
                  await ref.read(settingsServiceProvider).setLanguage('en');
                },
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(
              'OneVault is only available in English right now. More '
              'languages may be added in a future update.',
              style: AppTextStyles.secondary(colors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
