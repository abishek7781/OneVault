import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../services/crypto_service.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_theme.dart';

/// Decrypts and shows an attached file. Images render inline; other file
/// types get a card with an "Open externally" action that decrypts to a
/// temporary file and hands it to the OS's own viewer, rather than pulling
/// in an in-app PDF/document viewer package — see DECISIONS.md.
class AttachmentPreviewScreen extends ConsumerStatefulWidget {
  const AttachmentPreviewScreen({
    super.key,
    required this.filePath,
    required this.fileName,
  });

  final String filePath;
  final String fileName;

  @override
  ConsumerState<AttachmentPreviewScreen> createState() =>
      _AttachmentPreviewScreenState();
}

class _AttachmentPreviewScreenState
    extends ConsumerState<AttachmentPreviewScreen> {
  static const _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.webp',
    '.bmp',
  };

  Uint8List? _bytes;
  String? _errorMessage;
  String? _tempFilePath;
  bool _opening = false;

  bool get _isImage =>
      _imageExtensions.contains(p.extension(widget.fileName).toLowerCase());

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    final tempPath = _tempFilePath;
    if (tempPath != null) {
      File(tempPath).delete().ignore();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final file = File(widget.filePath);
    if (!await file.exists()) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'This file is missing from the device. It may have been removed '
            'outside the app, or lost in a reinstall.';
      });
      return;
    }

    try {
      final bytes = await CryptoService.instance.decryptFileBytes(file);
      if (!mounted) return;
      setState(() => _bytes = bytes);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'This file could not be decrypted. If you restored a different '
            'backup since it was added, its encryption key may no longer match.';
      });
    }
  }

  Future<void> _openExternally() async {
    final bytes = _bytes;
    if (bytes == null || _opening) return;

    setState(() => _opening = true);
    try {
      var tempPath = _tempFilePath;
      if (tempPath == null) {
        final tempDir = await getTemporaryDirectory();
        tempPath = p.join(tempDir.path, widget.fileName);
        await File(tempPath).writeAsBytes(bytes);
        _tempFilePath = tempPath;
      }
      final result = await OpenFilex.open(tempPath);
      if (!mounted) return;
      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open this file: ${result.message}'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(glassColorsProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.fileName, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
      ),
      body: AppBackground(
        child: SafeArea(child: Center(child: _buildContent(colors))),
      ),
    );
  }

  Widget _buildContent(GlassColors colors) {
    final errorMessage = _errorMessage;
    if (errorMessage != null) {
      return _message(colors, Icons.error_outline, errorMessage);
    }
    final bytes = _bytes;
    if (bytes == null) {
      return CircularProgressIndicator(color: colors.text);
    }
    if (_isImage) {
      return InteractiveViewer(child: Image.memory(bytes));
    }
    return _message(
      colors,
      Icons.insert_drive_file_outlined,
      'Preview not available for this file type.\n${widget.fileName}',
      showOpenButton: true,
    );
  }

  Widget _message(
    GlassColors colors,
    IconData icon,
    String text, {
    bool showOpenButton = false,
  }) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.text),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.text),
            ),
            if (showOpenButton) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _opening ? null : _openExternally,
                icon: _opening
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.open_in_new),
                label: const Text('Open externally'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
