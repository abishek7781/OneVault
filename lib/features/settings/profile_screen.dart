import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// A lightweight, fully offline local profile (name + email) — OneVault
/// has no online account system, so this is display/personalization only,
/// not authentication. See DECISIONS.md.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final _nameController = TextEditingController(
    text: ref.read(userNameProvider) ?? '',
  );
  late final _emailController = TextEditingController(
    text: ref.read(userEmailProvider) ?? '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final settings = ref.read(settingsServiceProvider);
    await settings.setUserName(name);
    await settings.setUserEmail(email);
    ref.read(userNameProvider.notifier).state = name;
    ref.read(userEmailProvider.notifier).state = email;
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check),
            tooltip: 'Save',
          ),
          const SizedBox(width: AppSpacing.s8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              child: Column(
                children: [
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Name'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email (optional)',
                    ),
                    textInputAction: TextInputAction.done,
                    onEditingComplete: () => FocusScope.of(context).unfocus(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(
              'Stored only on this device — OneVault has no online account, '
              'this is just how the app greets you.',
              style: AppTextStyles.secondary(colors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
