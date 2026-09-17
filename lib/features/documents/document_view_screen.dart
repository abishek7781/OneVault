import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../providers/database_providers.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_theme.dart';
import 'attachment_row.dart';
import 'document_category_labels.dart';
import 'document_form_screen.dart';

/// Read-only document detail. The pencil icon (top right) opens the
/// editable form; tapping an attachment opens its preview directly, no
/// need to enter edit mode first.
class DocumentViewScreen extends ConsumerStatefulWidget {
  const DocumentViewScreen({super.key, required this.documentId});

  final String documentId;

  @override
  ConsumerState<DocumentViewScreen> createState() => _DocumentViewScreenState();
}

class _DocumentViewScreenState extends ConsumerState<DocumentViewScreen> {
  Document? _document;
  List<Attachment> _attachments = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(documentRepositoryProvider);
    final doc = await repo.getById(widget.documentId);
    final attachments = doc == null
        ? const <Attachment>[]
        : await repo.getAttachments(widget.documentId);
    if (!mounted) return;
    setState(() {
      _document = doc;
      _attachments = attachments;
      _loading = false;
    });
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DocumentFormScreen(documentId: widget.documentId),
      ),
    );
    // The document may have been edited or deleted while we were away.
    if (mounted) {
      setState(() => _loading = true);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(glassColorsProvider);
    final document = _document;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Document'),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
        actions: [
          if (document != null)
            IconButton(onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: _loading
              ? Center(child: CircularProgressIndicator(color: colors.text))
              : document == null
              ? _DeletedNotice(colors: colors)
              : _ViewBody(
                  document: document,
                  attachments: _attachments,
                  colors: colors,
                ),
        ),
      ),
    );
  }
}

class _ViewBody extends StatelessWidget {
  const _ViewBody({
    required this.document,
    required this.attachments,
    required this.colors,
  });

  final Document document;
  final List<Attachment> attachments;
  final GlassColors colors;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                document.title,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                document.category.label,
                style: TextStyle(color: colors.textMuted),
              ),
              Divider(height: 32, color: colors.cardBorder),
              _Field(
                label: 'Document number',
                value: document.documentNumber,
                colors: colors,
              ),
              _Field(
                label: 'Issue date',
                value: document.issueDate == null
                    ? null
                    : DateFormat.yMMMd().format(document.issueDate!),
                colors: colors,
              ),
              _Field(
                label: 'Expiry date',
                value: document.expiryDate == null
                    ? null
                    : DateFormat.yMMMd().format(document.expiryDate!),
                colors: colors,
              ),
              _Field(
                label: 'Reminder',
                value: '${document.reminderDaysBefore} days before expiry',
                colors: colors,
              ),
              _Field(label: 'Notes', value: document.notes, colors: colors),
            ],
          ),
        ),
        if (attachments.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Attachments',
            style: TextStyle(
              color: colors.text,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final attachment in attachments)
                  AttachmentRow(
                    fileName: attachment.fileName,
                    filePath: attachment.filePath,
                    textColor: colors.text,
                    mutedColor: colors.textMuted,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.colors,
  });

  final String label;
  final String? value;
  final GlassColors colors;

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: colors.textMuted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(value!, style: TextStyle(color: colors.text, fontSize: 15)),
        ],
      ),
    );
  }
}

class _DeletedNotice extends StatelessWidget {
  const _DeletedNotice({required this.colors});

  final GlassColors colors;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          child: Text(
            'This document was deleted.',
            style: TextStyle(color: colors.text),
          ),
        ),
      ),
    );
  }
}
