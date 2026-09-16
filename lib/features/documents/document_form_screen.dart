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
import 'document_category_labels.dart';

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
  String? _filePath;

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
    final doc = await ref.read(documentRepositoryProvider).getById(widget.documentId!);
    if (!mounted) return;
    if (doc != null) {
      _titleController.text = doc.title;
      _documentNumberController.text = doc.documentNumber ?? '';
      _notesController.text = doc.notes ?? '';
      _reminderDaysController.text = doc.reminderDaysBefore.toString();
      _category = doc.category;
      _issueDate = doc.issueDate;
      _expiryDate = doc.expiryDate;
      _filePath = doc.filePath;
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

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    final picked = result?.files.single.path;
    if (picked == null) return;

    final docsDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(docsDir.path, 'attachments'));
    await attachmentsDir.create(recursive: true);

    final ext = p.extension(picked);
    final storedPath = p.join(attachmentsDir.path, '${const Uuid().v4()}$ext');
    await CryptoService.instance.encryptFile(File(picked), File(storedPath));

    setState(() => _filePath = storedPath);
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
      filePath: Value(_filePath),
      reminderDaysBefore: Value(reminderDays),
    );

    final repo = ref.read(documentRepositoryProvider);
    final id = widget.isEditing ? widget.documentId! : await repo.create(companion);
    if (widget.isEditing) {
      await repo.update(id, companion);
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
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Document' : 'Add Document'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (widget.isEditing)
            IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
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
                              style: glassInputTextStyle,
                              decoration: glassInputDecoration('Title'),
                              validator: (value) => (value == null || value.trim().isEmpty)
                                  ? 'Title is required'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<DocumentCategory>(
                              initialValue: _category,
                              style: glassInputTextStyle,
                              dropdownColor: const Color(0xFF2A4B7C),
                              decoration: glassInputDecoration('Category'),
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
                              style: glassInputTextStyle,
                              decoration: glassInputDecoration('Document number (optional)'),
                            ),
                            const SizedBox(height: 8),
                            _DatePickerTile(
                              label: 'Issue date',
                              date: _issueDate,
                              onTap: () => _pickDate(isIssueDate: true),
                              onClear: () => setState(() => _issueDate = null),
                            ),
                            _DatePickerTile(
                              label: 'Expiry date',
                              date: _expiryDate,
                              onTap: () => _pickDate(isIssueDate: false),
                              onClear: () => setState(() => _expiryDate = null),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _reminderDaysController,
                              style: glassInputTextStyle,
                              decoration: glassInputDecoration('Remind me (days before expiry)'),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _notesController,
                              style: glassInputTextStyle,
                              decoration: glassInputDecoration('Notes (optional)'),
                              maxLines: 3,
                            ),
                            const SizedBox(height: 8),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.attach_file, color: Colors.white),
                              title: Text(
                                _filePath == null ? 'No file attached' : p.basename(_filePath!),
                                style: const TextStyle(color: Colors.white),
                              ),
                              trailing: Wrap(
                                spacing: 4,
                                children: [
                                  if (_filePath != null)
                                    IconButton(
                                      icon: const Icon(Icons.close, color: Colors.white),
                                      onPressed: () => setState(() => _filePath = null),
                                    ),
                                  TextButton(
                                    onPressed: _pickFile,
                                    child: const Text(
                                      'Attach',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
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
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(color: Colors.white)),
      subtitle: Text(
        date == null ? 'Not set' : DateFormat.yMMMd().format(date!),
        style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
      ),
      trailing: date == null
          ? const Icon(Icons.chevron_right, color: Colors.white)
          : IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: onClear,
            ),
      onTap: onTap,
    );
  }
}
