import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/backup_providers.dart';
import '../../services/backup_service.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/tap_depth.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  Future<void> _createBackup() async {
    final passphrase = await _promptPassphrase(context, requireConfirmation: true);
    if (passphrase == null) return;

    setState(() => _busy = true);
    try {
      final path = await ref.read(backupServiceProvider).createBackupFile(passphrase);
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

    final passphrase = await _promptPassphrase(context, requireConfirmation: false);
    if (passphrase == null) return;

    setState(() => _busy = true);
    try {
      final json = await File(path).readAsString();
      final count = await ref.read(backupServiceProvider).importFromJson(json, passphrase);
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

  Future<String?> _promptPassphrase(BuildContext context, {required bool requireConfirmation}) {
    return showDialog<String>(
      context: context,
      builder: (context) => _PassphraseDialog(requireConfirmation: requireConfirmation),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Backup'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                child: Text(
                  'Backups are protected by a passphrase you choose. Everything '
                  'sensitive stays encrypted — the passphrase never leaves this '
                  'device and isn\'t stored anywhere.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
                ),
              ),
              const SizedBox(height: 16),
              TapDepth(
                onTap: _busy ? null : _createBackup,
                child: GlassCard(
                  child: Row(
                    children: [
                      const Icon(Icons.upload_outlined, color: Colors.white),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Create backup', style: TextStyle(color: Colors.white)),
                            Text(
                              'Saves all documents to a local backup file',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TapDepth(
                onTap: _busy ? null : _restoreBackup,
                child: GlassCard(
                  child: Row(
                    children: [
                      const Icon(Icons.download_outlined, color: Colors.white),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Restore backup', style: TextStyle(color: Colors.white)),
                            Text(
                              'Import documents from a backup file',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_busy) ...[
                const SizedBox(height: 24),
                const Center(child: CircularProgressIndicator(color: Colors.white)),
              ],
            ],
          ),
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
  String? _error;

  @override
  void dispose() {
    _passphraseController.dispose();
    _confirmController.dispose();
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
          ),
          if (widget.requireConfirmation) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm passphrase'),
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
