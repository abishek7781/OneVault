import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/lock_providers.dart';
import '../../providers/settings_providers.dart';
import '../../services/store_service.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../backup/backup_screen.dart';
import '../documents/document_category_labels.dart';
import 'about_screen.dart';
import 'auto_lock_screen.dart';
import 'default_category_screen.dart';
import 'language_screen.dart';
import 'profile_screen.dart';
import 'reminders_settings_screen.dart';
import 'text_size_screen.dart';

const _autoLockLabels = <int, String>{
  0: 'Immediately',
  1: 'After 1 minute',
  5: 'After 5 minutes',
  15: 'After 15 minutes',
};

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool? _biometricsDeviceAvailable;

  @override
  void initState() {
    super.initState();
    ref.read(appLockServiceProvider).canUseBiometrics().then((available) {
      if (mounted) setState(() => _biometricsDeviceAvailable = available);
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? context.colors.error : null,
      ),
    );
  }

  Future<void> _changePin() async {
    final currentPin = await showDialog<String>(
      context: context,
      builder: (context) =>
          const _PinDialog(title: 'Current PIN', requireConfirmation: false),
    );
    if (currentPin == null) return;

    final ok = await ref.read(appLockServiceProvider).verifyPin(currentPin);
    if (!mounted) return;
    if (!ok) {
      _showMessage('Current PIN is incorrect.', isError: true);
      return;
    }

    final newPin = await showDialog<String>(
      context: context,
      builder: (context) =>
          const _PinDialog(title: 'New PIN', requireConfirmation: true),
    );
    if (newPin == null) return;

    try {
      await ref.read(appLockServiceProvider).setPin(newPin);
      if (mounted) _showMessage('PIN updated.');
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to update PIN. Please try again.', isError: true);
      }
    }
  }

  Future<void> _toggleBiometrics(bool enabled) async {
    ref.read(biometricsEnabledProvider.notifier).state = enabled;
    await ref.read(settingsServiceProvider).setBiometricsEnabled(enabled);
  }

  Future<void> _rateApp() async {
    final result = await ref.read(storeServiceProvider).openStoreListing();
    if (!mounted) return;
    switch (result) {
      case StoreOpenResult.opened:
        break;
      case StoreOpenResult.unavailable:
        _showMessage("OneVault isn't published yet — check back soon.");
      case StoreOpenResult.failed:
        _showMessage('Unable to open the app store.', isError: true);
    }
  }

  Future<void> _sendFeedback() async {
    final version =
        ref.read(packageInfoProvider).valueOrNull?.version ?? '1.0.0';
    final result = await ref
        .read(storeServiceProvider)
        .sendFeedback(appVersion: version);
    if (!mounted) return;
    switch (result) {
      case FeedbackOpenResult.opened:
        break;
      case FeedbackOpenResult.noMailClient:
        _showMessage(
          'No email app is available on this device.',
          isError: true,
        );
      case FeedbackOpenResult.failed:
        _showMessage('Unable to open your email app.', isError: true);
    }
  }

  void _lockNow() {
    ref.read(isUnlockedProvider.notifier).state = false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = ref.watch(userNameProvider);
    final email = ref.watch(userEmailProvider);
    final themeMode = ref.watch(themeModeProvider);
    final textScale = ref.watch(textScaleProvider);
    final biometricsEnabled = ref.watch(biometricsEnabledProvider);
    final autoLockMinutes = ref.watch(autoLockMinutesProvider);
    final defaultCategory = ref.watch(defaultCategoryProvider);
    final language = ref.watch(languageProvider);
    final packageInfo = ref.watch(packageInfoProvider).valueOrNull;
    final biometricsDeviceAvailable = _biometricsDeviceAvailable;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s16,
            AppSpacing.s16,
            AppSpacing.s32,
          ),
          children: [
            Text(
              'Settings',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              'Manage your account, security and app preferences.',
              style: AppTextStyles.secondary(colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s24),
            AppCard(
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Row(
                children: [
                  _Avatar(name: name),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (name == null || name.trim().isEmpty)
                              ? 'Add your name'
                              : name.trim(),
                          style: AppTextStyles.cardTitle(colors.textPrimary),
                        ),
                        Text(
                          (email == null || email.trim().isEmpty)
                              ? 'Add your email'
                              : email.trim(),
                          style: AppTextStyles.secondary(colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.textTertiary),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            _SectionHeading(icon: Icons.palette_outlined, label: 'Appearance'),
            const SizedBox(height: AppSpacing.s8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    child: _ThemeRow(
                      selected: themeMode,
                      onChanged: (mode) {
                        ref.read(themeModeProvider.notifier).state = mode;
                        ref.read(settingsServiceProvider).setThemeMode(mode);
                        final resolvedIsDark = mode == ThemeMode.system
                            ? MediaQuery.platformBrightnessOf(context) ==
                                  Brightness.dark
                            : mode == ThemeMode.dark;
                        ref.read(isDarkModeProvider.notifier).state =
                            resolvedIsDark;
                      },
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _SettingsRow(
                    icon: Icons.format_size,
                    iconColor: colors.textSecondary,
                    title: 'Text size',
                    subtitle: 'Adjust app text size',
                    trailingText: textScale.label,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TextSizeScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            _SectionHeading(
              icon: Icons.shield_outlined,
              label: 'Data & Security',
            ),
            const SizedBox(height: AppSpacing.s8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsRow(
                    icon: Icons.cloud_outlined,
                    iconColor: colors.primary,
                    title: 'Backup & Restore',
                    subtitle: 'Keep your data safe',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BackupScreen()),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _SettingsRow(
                    icon: Icons.lock_outline,
                    iconColor: colors.success,
                    title: 'Change PIN',
                    subtitle: 'Update your security PIN',
                    onTap: _changePin,
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    child: _SettingsRowContent(
                      icon: Icons.fingerprint,
                      iconColor: const Color(0xFF9B6BD9),
                      title: 'Use Biometrics',
                      subtitle: biometricsDeviceAvailable == false
                          ? "Not available on this device"
                          : 'Face ID / Touch ID',
                      trailing: Switch(
                        value:
                            biometricsEnabled &&
                            biometricsDeviceAvailable != false,
                        onChanged: biometricsDeviceAvailable == false
                            ? null
                            : _toggleBiometrics,
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _SettingsRow(
                    icon: Icons.timer_outlined,
                    iconColor: colors.error,
                    title: 'Auto Lock',
                    subtitle: 'Automatically lock the app',
                    trailingText: _autoLockLabels[autoLockMinutes],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AutoLockScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            _SectionHeading(icon: Icons.tune, label: 'Preferences'),
            const SizedBox(height: AppSpacing.s8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsRow(
                    icon: Icons.notifications_outlined,
                    iconColor: colors.warning,
                    title: 'Reminders',
                    subtitle: 'Manage notification settings',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const RemindersSettingsScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _SettingsRow(
                    icon: Icons.description_outlined,
                    iconColor: colors.primary,
                    title: 'Default Document Category',
                    subtitle: 'Set a default category',
                    trailingText: defaultCategory?.label ?? 'None',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DefaultCategoryScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _SettingsRow(
                    icon: Icons.language_outlined,
                    iconColor: const Color(0xFF9B6BD9),
                    title: 'Language',
                    subtitle: 'Choose your preferred language',
                    trailingText: language == 'en' ? 'English' : language,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LanguageScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            _SectionHeading(icon: Icons.info_outline, label: 'About'),
            const SizedBox(height: AppSpacing.s8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsRow(
                    icon: Icons.info_outline,
                    iconColor: colors.primary,
                    title: 'App Version',
                    subtitle: packageInfo == null
                        ? 'OneVault'
                        : 'OneVault v${packageInfo.version}',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AboutScreen()),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _SettingsRow(
                    icon: Icons.star_outline,
                    iconColor: colors.success,
                    title: 'Rate OneVault',
                    subtitle: 'Support us on the App Store',
                    onTap: _rateApp,
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _SettingsRow(
                    icon: Icons.chat_bubble_outline,
                    iconColor: colors.error,
                    title: 'Send Feedback',
                    subtitle: 'Help us improve',
                    onTap: _sendFeedback,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            AppCard(
              color: colors.error.withValues(alpha: 0.08),
              borderColor: colors.error.withValues(alpha: 0.24),
              onTap: _lockNow,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, color: colors.error, size: 20),
                  const SizedBox(width: AppSpacing.s8),
                  Text(
                    'Lock OneVault',
                    style: AppTextStyles.buttonLabel(colors.error),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String? name;

  String get _initials {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return '?';
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CircleAvatar(
      radius: 26,
      backgroundColor: colors.primary.withValues(alpha: 0.14),
      child: Text(
        _initials,
        style: AppTextStyles.cardTitle(colors.primary).copyWith(fontSize: 18),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(icon, size: 16, color: colors.textSecondary),
        const SizedBox(width: AppSpacing.s8),
        Text(label, style: AppTextStyles.sectionHeading(colors.textSecondary)),
      ],
    );
  }
}

/// A tappable row: icon badge, title/subtitle, and either a trailing value
/// string + chevron, or nothing (when only the chevron is needed).
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingText,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: _SettingsRowContent(
          icon: icon,
          iconColor: iconColor,
          title: title,
          subtitle: subtitle,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: AppTextStyles.secondary(colors.textSecondary),
                ),
                const SizedBox(width: AppSpacing.s4),
              ],
              Icon(Icons.chevron_right, color: colors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// The shared visual content (icon badge + title/subtitle + trailing) used
/// by both [_SettingsRow] and the two rows ("Theme", "Use Biometrics")
/// that need a non-chevron trailing control instead.
class _SettingsRowContent extends StatelessWidget {
  const _SettingsRowContent({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: AppRadius.mdRadius,
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: AppSpacing.s16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body(
                  colors.textPrimary,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.secondary(colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        trailing,
      ],
    );
  }
}

/// The "Theme" settings row. The segmented control (icon + 3 text pills)
/// needs a fair amount of horizontal room; on narrow phones there isn't
/// enough space left next to the title/subtitle to fit it without
/// squeezing or overflowing, so below [_stackBreakpoint] it drops onto its
/// own line instead of sitting beside the text.
class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.selected, required this.onChanged});

  final ThemeMode selected;
  final ValueChanged<ThemeMode> onChanged;

  static const _stackBreakpoint = 340.0;

  @override
  Widget build(BuildContext context) {
    final segmentedControl = _ThemeSegmentedControl(
      selected: selected,
      onChanged: onChanged,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _stackBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SettingsRowContent(
                icon: Icons.wb_sunny_outlined,
                iconColor: context.colors.primary,
                title: 'Theme',
                subtitle: 'Follow your device settings',
                trailing: const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.s12),
              Center(child: segmentedControl),
            ],
          );
        }
        return _SettingsRowContent(
          icon: Icons.wb_sunny_outlined,
          iconColor: context.colors.primary,
          title: 'Theme',
          subtitle: 'Follow your device settings',
          trailing: segmentedControl,
        );
      },
    );
  }
}

class _ThemeSegmentedControl extends StatelessWidget {
  const _ThemeSegmentedControl({
    required this.selected,
    required this.onChanged,
  });

  final ThemeMode selected;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final mode in ThemeMode.values) _segment(context, colors, mode),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, OneVaultColors colors, ThemeMode mode) {
    final isSelected = mode == selected;
    final label = switch (mode) {
      ThemeMode.system => 'System',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
    return GestureDetector(
      onTap: () => onChanged(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: AppSpacing.s8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : Colors.transparent,
          borderRadius: AppRadius.pillRadius,
        ),
        child: Text(
          label,
          style: AppTextStyles.caption(
            isSelected ? colors.onPrimary : colors.textSecondary,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.title, required this.requireConfirmation});

  final String title;
  final bool requireConfirmation;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  final _confirmFocusNode = FocusNode();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    _confirmFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _pinController.text.trim();
    if (pin.length < 4) {
      setState(() => _error = 'PIN must be at least 4 digits');
      return;
    }
    if (widget.requireConfirmation && pin != _confirmController.text.trim()) {
      setState(() => _error = 'PINs do not match');
      return;
    }
    Navigator.of(context).pop(pin);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _pinController,
            obscureText: true,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'PIN'),
            textInputAction: widget.requireConfirmation
                ? TextInputAction.next
                : TextInputAction.done,
            onEditingComplete: () {
              if (widget.requireConfirmation) {
                _confirmFocusNode.requestFocus();
              } else {
                FocusScope.of(context).unfocus();
                _submit();
              }
            },
          ),
          if (widget.requireConfirmation) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              focusNode: _confirmFocusNode,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Confirm PIN'),
              textInputAction: TextInputAction.done,
              onEditingComplete: () {
                FocusScope.of(context).unfocus();
                _submit();
              },
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Continue')),
      ],
    );
  }
}
