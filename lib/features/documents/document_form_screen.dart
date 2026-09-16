import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../data/database.dart';
import '../../providers/database_providers.dart';
import '../../providers/notification_providers.dart';
import '../../services/crypto_service.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_input.dart';
import '../../theme/glass_theme.dart';
import 'attachment_row.dart';
import 'document_category_labels.dart';

/// A file attached in this editing session. [id] is null for a file just
/// picked and not yet saved to the document; non-null once it corresponds
/// to a persisted `Attachment` row.
class _AttachmentDraft {
  const _AttachmentDraft({this.id, required this.filePath, required this.fileName});

  final String? id;
  final String filePath;
  final String fileName;
}

/// Add/edit form for a single document. Pass [documentId] to edit an
/// existing document, or leave it null to create a new one.
class DocumentFormScreen extends ConsumerStatefulWidget {
  const DocumentFormScreen({super.key, this.documentId});

  final String? documentId;

  bool get isEditing => documentId != null;

  @override
  ConsumerState<DocumentFormScreen> createState() => _DocumentFormScreenState();
}

class _DocumentFormScreenState extends ConsumerState<DocumentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _documentNumberController = TextEditingController();
  final _notesController = TextEditingController();
  final _reminderDaysController = TextEditingController(text: '30');

  DocumentCategory _category = DocumentCategory.other;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  List<_AttachmentDraft> _attachments = [];
  Set<String> _originalAttachmentIds = {};

  bool _loading = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      if (widget.isEditing) {
        _loadExisting();
      }
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    final repo = ref.read(documentRepositoryProvider);
    final doc = await repo.getById(widget.documentId!);
    final attachments = await repo.getAttachments(widget.documentId!);
    if (!mounted) return;
    if (doc != null) {
      _titleController.text = doc.title;
      _documentNumberController.text = doc.documentNumber ?? '';
      _notesController.text = doc.notes ?? '';
      _reminderDaysController.text = doc.reminderDaysBefore.toString();
      _category = doc.category;
      _issueDate = doc.issueDate;
      _expiryDate = doc.expiryDate;
      _attachments = [
        for (final a in attachments)
          _AttachmentDraft(id: a.id, filePath: a.filePath, fileName: a.fileName),
      ];
      _originalAttachmentIds = attachments.map((a) => a.id).toSet();
    }
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _documentNumberController.dispose();
    _notesController.dispose();
    _reminderDaysController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isIssueDate}) async {
    final now = DateTime.now();
    final initial = (isIssueDate ? _issueDate : _expiryDate) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isIssueDate) {
        _issueDate = picked;
      } else {
        _expiryDate = picked;
      }
    });
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any, allowMultiple: true);
    final files = result?.files ?? const [];
    if (files.isEmpty) return;

    final docsDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(docsDir.path, 'attachments'));
    await attachmentsDir.create(recursive: true);

    final newDrafts = <_AttachmentDraft>[];
    for (final file in files) {
      final path = file.path;
      if (path == null) continue;
      final ext = p.extension(path);
      final storedPath = p.join(attachmentsDir.path, '${const Uuid().v4()}$ext');
      await CryptoService.instance.encryptFile(File(path), File(storedPath));
      newDrafts.add(_AttachmentDraft(filePath: storedPath, fileName: p.basename(path)));
    }
    if (!mounted) return;
    setState(() => _attachments = [..._attachments, ...newDrafts]);
  }

  Future<void> _removeAttachment(_AttachmentDraft draft) async {
    setState(() => _attachments = _attachments.where((a) => a != draft).toList());
    if (draft.id == null) {
      // Not yet persisted (picked this session) — safe to delete now.
      try {
        await File(draft.filePath).delete();
      } catch (_) {
        // Best-effort — nothing to reconcile if it's already gone.
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final reminderDays = int.tryParse(_reminderDaysController.text.trim()) ?? 30;
    final companion = DocumentsCompanion(
      title: Value(_titleController.text.trim()),
      category: Value(_category),
      documentNumber: Value(_emptyToNull(_documentNumberController.text)),
      issueDate: Value(_issueDate),
      expiryDate: Value(_expiryDate),
      notes: Value(_emptyToNull(_notesController.text)),
      reminderDaysBefore: Value(reminderDays),
    );

    final repo = ref.read(documentRepositoryProvider);
    final id = widget.isEditing ? widget.documentId! : await repo.create(companion);
    if (widget.isEditing) {
      await repo.update(id, companion);
    }

    final keptIds = _attachments.where((a) => a.id != null).map((a) => a.id!).toSet();
    for (final removedId in _originalAttachmentIds.difference(keptIds)) {
      await repo.removeAttachment(removedId);
    }
    for (final draft in _attachments.where((a) => a.id == null)) {
      await repo.addAttachment(id, filePath: draft.filePath, fileName: draft.fileName);
    }

    final saved = await repo.getById(id);
    if (saved != null) {
      await ref.read(notificationServiceProvider).scheduleReminder(saved);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(documentRepositoryProvider).delete(widget.documentId!);
    await ref.read(notificationServiceProvider).cancelReminder(widget.documentId!);
    if (mounted) Navigator.of(context).pop();
  }

  String? _emptyToNull(String value) => value.trim().isEmpty ? null : value.trim();

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(glassColorsProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Document' : 'Add Document'),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
        actions: [
          if (widget.isEditing)
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: _loading
              ? Center(child: CircularProgressIndicator(color: colors.text))
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GlassCard(
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _titleController,
                              style: glassInputTextStyle(colors),
                              decoration: glassInputDecoration('Title', colors),
                              validator: (value) => (value == null || value.trim().isEmpty)
                                  ? 'Title is required'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<DocumentCategory>(
                              initialValue: _category,
                              style: glassInputTextStyle(colors),
                              dropdownColor: const Color(0xFF2A4B7C),
                              decoration: glassInputDecoration('Category', colors),
                              items: [
                                for (final category in DocumentCategory.values)
                                  DropdownMenuItem(
                                    value: category,
                                    child: Text(category.label),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) setState(() => _category = value);
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _documentNumberController,
                              style: glassInputTextStyle(colors),
                              decoration: glassInputDecoration('Document number (optional)', colors),
                            ),
                            const SizedBox(height: 8),
                            _DatePickerTile(
                              label: 'Issue date',
                              date: _issueDate,
                              colors: colors,
                              onTap: () => _pickDate(isIssueDate: true),
                              onClear: () => setState(() => _issueDate = null),
                            ),
                            _DatePickerTile(
                              label: 'Expiry date',
                              date: _expiryDate,
                              colors: colors,
                              onTap: () => _pickDate(isIssueDate: false),
                              onClear: () => setState(() => _expiryDate = null),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _reminderDaysController,
                              style: glassInputTextStyle(colors),
                              decoration:
                                  glassInputDecoration('Remind me (days before expiry)', colors),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _notesController,
                              style: glassInputTextStyle(colors),
                              decoration: glassInputDecoration('Notes (optional)', colors),
                              maxLines: 3,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text(
                            'Attachments',
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _pickFiles,
                            icon: Icon(Icons.add, color: colors.text),
                            label: Text('Add files', style: TextStyle(color: colors.text)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GlassCard(
                        padding: EdgeInsets.zero,
                        child: _attachments.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  'No files attached',
                                  style: TextStyle(color: colors.textMuted),
                                ),
                              )
                            : Column(
                                children: [
                                  for (final draft in _attachments)
                                    AttachmentRow(
                                      fileName: draft.fileName,
                                      filePath: draft.filePath,
                                      colors: colors,
                                      onRemove: () => _removeAttachment(draft),
                                    ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(onPressed: _save, child: const Text('Save')),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.colors,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final DateTime? date;
  final GlassColors colors;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: TextStyle(color: colors.text)),
      subtitle: Text(
        date == null ? 'Not set' : DateFormat.yMMMd().format(date!),
        style: TextStyle(color: colors.textMuted),
      ),
      trailing: date == null
          ? Icon(Icons.chevron_right, color: colors.text)
          : IconButton(
              icon: Icon(Icons.close, color: colors.text),
              onPressed: onClear,
            ),
      onTap: onTap,
    );
  }
}
