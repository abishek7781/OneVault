import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/backup_providers.dart';
import '../../services/backup_service.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/icon_badge.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  Future<void> _createBackup() async {
    final passphrase = await _promptPassphrase(
      context,
      requireConfirmation: true,
    );
    if (passphrase == null) return;

    setState(() => _busy = true);
    try {
      final path = await ref
          .read(backupServiceProvider)
          .createBackupFile(passphrase);
      if (!mounted) return;
      _showMessage('Backup saved to:\n$path');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = result?.files.single.path;
    if (path == null) return;
    if (!mounted) return;

    final passphrase = await _promptPassphrase(
      context,
      requireConfirmation: false,
    );
    if (passphrase == null) return;

    setState(() => _busy = true);
    try {
      final json = await File(path).readAsString();
      final count = await ref
          .read(backupServiceProvider)
          .importFromJson(json, passphrase);
      if (!mounted) return;
      _showMessage('Restored $count document${count == 1 ? '' : 's'}.');
    } on BackupException catch (e) {
      if (!mounted) return;
      _showMessage(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<String?> _promptPassphrase(
    BuildContext context, {
    required bool requireConfirmation,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) =>
          _PassphraseDialog(requireConfirmation: requireConfirmation),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBadge(
                    icon: Icons.shield_outlined,
                    color: colors.primary,
                    size: 36,
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Text(
                      'Backups are protected by a passphrase you choose. '
                      'Everything sensitive stays encrypted — the passphrase '
                      'never leaves this device and isn\'t stored anywhere, '
                      'so keep it safe: it can\'t be recovered if lost.',
                      style: AppTextStyles.secondary(colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ActionRow(
                    icon: Icons.upload_outlined,
                    iconColor: colors.primary,
                    title: 'Create backup',
                    subtitle: 'Saves all documents to a local backup file',
                    busy: _busy,
                    onTap: _busy ? null : _createBackup,
                  ),
                  Divider(
                    height: 1,
                    color: colors.border,
                    indent: 16,
                    endIndent: 16,
                  ),
                  _ActionRow(
                    icon: Icons.download_outlined,
                    iconColor: colors.success,
                    title: 'Restore backup',
                    subtitle: 'Import documents from a backup file',
                    busy: _busy,
                    onTap: _busy ? null : _restoreBackup,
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

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Row(
          children: [
            IconBadge(icon: icon, color: iconColor),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.body(
                      colors.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.secondary(colors.textSecondary),
                  ),
                ],
              ),
            ),
            if (busy)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.primary,
                ),
              )
            else
              Icon(Icons.chevron_right, color: colors.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog({required this.requireConfirmation});

  final bool requireConfirmation;

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _passphraseController = TextEditingController();
  final _confirmController = TextEditingController();
  final _confirmFocusNode = FocusNode();
  String? _error;

  @override
  void dispose() {
    _passphraseController.dispose();
    _confirmController.dispose();
    _confirmFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final passphrase = _passphraseController.text;
    if (passphrase.length < 6) {
      setState(() => _error = 'Passphrase must be at least 6 characters');
      return;
    }
    if (widget.requireConfirmation && passphrase != _confirmController.text) {
      setState(() => _error = 'Passphrases do not match');
      return;
    }
    Navigator.of(context).pop(passphrase);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Backup passphrase'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _passphraseController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Passphrase'),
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
              decoration: const InputDecoration(
                labelText: 'Confirm passphrase',
              ),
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
