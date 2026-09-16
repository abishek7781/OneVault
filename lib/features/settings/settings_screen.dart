import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/lock_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_theme.dart';
import '../../theme/icon_badge.dart';
import '../../theme/tap_depth.dart';
import '../backup/backup_screen.dart';
import 'user_guide_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<void> _changeName() async {
    final current = ref.read(userNameProvider) ?? '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _TextFieldDialog(
        title: 'Your name',
        label: 'Name',
        initialValue: current,
      ),
    );
    if (name == null || name.trim().isEmpty) return;

    await ref.read(settingsServiceProvider).setUserName(name.trim());
    ref.read(userNameProvider.notifier).state = name.trim();
    if (mounted) _showMessage('Name updated.');
  }

  Future<void> _changePin() async {
    final currentPin = await showDialog<String>(
      context: context,
      builder: (context) => const _PinDialog(title: 'Current PIN', requireConfirmation: false),
    );
    if (currentPin == null) return;

    final ok = await ref.read(appLockServiceProvider).verifyPin(currentPin);
    if (!mounted) return;
    if (!ok) {
      _showMessage('Incorrect PIN.', isError: true);
      return;
    }

    final newPin = await showDialog<String>(
      context: context,
      builder: (context) => const _PinDialog(title: 'New PIN', requireConfirmation: true),
    );
    if (newPin == null) return;

    await ref.read(appLockServiceProvider).setPin(newPin);
    if (mounted) _showMessage('PIN updated.');
  }

  void _lockNow() {
    ref.read(isUnlockedProvider.notifier).state = false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(glassColorsProvider);
    final isDark = ref.watch(isDarkModeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final name = ref.watch(userNameProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
      ),
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Row(
                  children: [
                    IconBadge(icon: Icons.person_outline, color: colors.text, size: 48),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        (name == null || name.isEmpty) ? 'Add your name' : name,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _changeName,
                      icon: Icon(Icons.edit_outlined, color: colors.text),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionLabel('Appearance', colors: colors),
              const SizedBox(height: 8),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconBadge(
                          icon: isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                          color: colors.text,
                        ),
                        const SizedBox(width: 16),
                        Text('Appearance', style: TextStyle(color: colors.text)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('System')),
                        ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selection) {
                        final mode = selection.first;
                        ref.read(themeModeProvider.notifier).state = mode;
                        ref.read(settingsServiceProvider).setThemeMode(mode);
                        final resolvedIsDark = mode == ThemeMode.system
                            ? MediaQuery.platformBrightnessOf(context) == Brightness.dark
                            : mode == ThemeMode.dark;
                        ref.read(isDarkModeProvider.notifier).state = resolvedIsDark;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionLabel('Data & Security', colors: colors),
              const SizedBox(height: 8),
              TapDepth(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BackupScreen()),
                ),
                child: _SettingsRow(
                  icon: Icons.backup_outlined,
                  label: 'Backup & restore',
                  colors: colors,
                ),
              ),
              const SizedBox(height: 12),
              TapDepth(
                onTap: _changePin,
                child: _SettingsRow(
                  icon: Icons.password_outlined,
                  label: 'Change PIN',
                  colors: colors,
                ),
              ),
              const SizedBox(height: 12),
              TapDepth(
                onTap: _lockNow,
                child: _SettingsRow(
                  icon: Icons.lock_outline,
                  label: 'Lock now',
                  colors: colors,
                ),
              ),
              const SizedBox(height: 24),
              _SectionLabel('Help', colors: colors),
              const SizedBox(height: 8),
              TapDepth(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const UserGuideScreen()),
                ),
                child: _SettingsRow(
                  icon: Icons.menu_book_outlined,
                  label: 'User guide',
                  colors: colors,
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text('OneVault · Version 1.0.0', style: TextStyle(color: colors.textMuted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title, {required this.colors});

  final String title;
  final GlassColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: colors.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.icon, required this.label, required this.colors});

  final IconData icon;
  final String label;
  final GlassColors colors;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          IconBadge(icon: icon, color: colors.text, size: 36),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: TextStyle(color: colors.text))),
          Icon(Icons.chevron_right, color: colors.textMuted),
        ],
      ),
    );
  }
}

class _TextFieldDialog extends StatefulWidget {
  const _TextFieldDialog({required this.title, required this.label, this.initialValue = ''});

  final String title;
  final String label;
  final String initialValue;

  @override
  State<_TextFieldDialog> createState() => _TextFieldDialogState();
}

class _TextFieldDialogState extends State<_TextFieldDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        textCapitalization: TextCapitalization.words,
        autofocus: true,
        decoration: InputDecoration(labelText: widget.label),
        textInputAction: TextInputAction.done,
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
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
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Continue')),
      ],
    );
  }
}
