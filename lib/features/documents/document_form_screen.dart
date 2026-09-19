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
import '../../providers/settings_providers.dart';
import '../../services/crypto_service.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/icon_badge.dart';
import 'attachment_row.dart';
import 'document_category_labels.dart';
import 'document_scan.dart';

/// A file attached in this editing session. [id] is null for a file just
/// picked and not yet saved to the document; non-null once it corresponds
/// to a persisted `Attachment` row.
class _AttachmentDraft {
  const _AttachmentDraft({
    this.id,
    required this.filePath,
    required this.fileName,
  });

  final String? id;
  final String filePath;
  final String fileName;
}

const _reminderPresets = [7, 14, 30, 60, 90];

/// Add/edit form for a single document. Pass [documentId] to edit an
/// existing document, or leave it null to create a new one.
class DocumentFormScreen extends ConsumerStatefulWidget {
  const DocumentFormScreen({super.key, this.documentId, this.initialScan});

  final String? documentId;

  /// A document photo already captured (e.g. from the dashboard's "Scan"
  /// quick action) to pre-attach when creating a new document.
  final CapturedAttachment? initialScan;

  bool get isEditing => documentId != null;

  @override
  ConsumerState<DocumentFormScreen> createState() => _DocumentFormScreenState();
}

class _DocumentFormScreenState extends ConsumerState<DocumentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _documentNumberController = TextEditingController();
  final _notesController = TextEditingController();

  DocumentCategory _category = DocumentCategory.other;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  int _reminderDaysBefore = 30;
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
      } else {
        _applyDefaults();
      }
    }
  }

  void _applyDefaults() {
    final defaultCategory = ref.read(defaultCategoryProvider);
    final defaultReminderDays = ref.read(defaultReminderDaysProvider);
    final initialScan = widget.initialScan;
    setState(() {
      if (defaultCategory != null) _category = defaultCategory;
      _reminderDaysBefore = defaultReminderDays;
      if (initialScan != null) {
        _attachments = [
          _AttachmentDraft(
            filePath: initialScan.filePath,
            fileName: initialScan.fileName,
          ),
        ];
      }
    });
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
      _reminderDaysBefore = doc.reminderDaysBefore;
      _category = doc.category;
      _issueDate = doc.issueDate;
      _expiryDate = doc.expiryDate;
      _attachments = [
        for (final a in attachments)
          _AttachmentDraft(
            id: a.id,
            filePath: a.filePath,
            fileName: a.fileName,
          ),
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

  Future<void> _pickCategory() async {
    final picked = await showModalBottomSheet<DocumentCategory>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _CategoryPickerSheet(selected: _category),
    );
    if (picked != null) setState(() => _category = picked);
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
    );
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
      final storedPath = p.join(
        attachmentsDir.path,
        '${const Uuid().v4()}$ext',
      );
      await CryptoService.instance.encryptFile(File(path), File(storedPath));
      newDrafts.add(
        _AttachmentDraft(filePath: storedPath, fileName: p.basename(path)),
      );
    }
    if (!mounted) return;
    setState(() => _attachments = [..._attachments, ...newDrafts]);
  }

  Future<void> _scanDocument() async {
    final scanned = await captureDocumentScan();
    if (scanned == null || !mounted) return;
    setState(
      () => _attachments = [
        ..._attachments,
        _AttachmentDraft(
          filePath: scanned.filePath,
          fileName: scanned.fileName,
        ),
      ],
    );
  }

  Future<void> _removeAttachment(_AttachmentDraft draft) async {
    setState(
      () => _attachments = _attachments.where((a) => a != draft).toList(),
    );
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

    final companion = DocumentsCompanion(
      title: Value(_titleController.text.trim()),
      category: Value(_category),
      documentNumber: Value(_emptyToNull(_documentNumberController.text)),
      issueDate: Value(_issueDate),
      expiryDate: Value(_expiryDate),
      notes: Value(_emptyToNull(_notesController.text)),
      reminderDaysBefore: Value(_reminderDaysBefore),
    );

    final repo = ref.read(documentRepositoryProvider);
    final id = widget.isEditing
        ? widget.documentId!
        : await repo.create(companion);
    if (widget.isEditing) {
      await repo.update(id, companion);
    }

    final keptIds = _attachments
        .where((a) => a.id != null)
        .map((a) => a.id!)
        .toSet();
    for (final removedId in _originalAttachmentIds.difference(keptIds)) {
      await repo.removeAttachment(removedId);
    }
    for (final draft in _attachments.where((a) => a.id == null)) {
      await repo.addAttachment(
        id,
        filePath: draft.filePath,
        fileName: draft.fileName,
      );
    }

    final saved = await repo.getById(id);
    if (saved != null) {
      final reminderTime = ref.read(reminderTimeProvider);
      await ref
          .read(notificationServiceProvider)
          .scheduleReminder(saved, reminderTime);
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
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(documentRepositoryProvider).delete(widget.documentId!);
    await ref
        .read(notificationServiceProvider)
        .cancelReminder(widget.documentId!);
    if (mounted) Navigator.of(context).pop();
  }

  String? _emptyToNull(String value) =>
      value.trim().isEmpty ? null : value.trim();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Document' : 'Add Document'),
        actions: [
          if (widget.isEditing)
            IconButton(
              onPressed: _delete,
              icon: Icon(Icons.delete_outline, color: colors.error),
              tooltip: 'Delete',
            ),
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.check),
            tooltip: 'Save',
          ),
          const SizedBox(width: AppSpacing.s8),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: colors.primary))
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      AppSpacing.s8,
                      AppSpacing.s16,
                      AppSpacing.s32,
                    ),
                    children: [
                      const _SectionHeading(
                        icon: Icons.badge_outlined,
                        label: 'Basic Information',
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      AppCard(
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _titleController,
                              decoration: const InputDecoration(
                                labelText: 'Title',
                              ),
                              textInputAction: TextInputAction.done,
                              onEditingComplete: () =>
                                  FocusScope.of(context).unfocus(),
                              validator: (value) =>
                                  (value == null || value.trim().isEmpty)
                                  ? 'Title is required'
                                  : null,
                            ),
                            const SizedBox(height: AppSpacing.s16),
                            _SelectField(
                              label: 'Category',
                              value: _category.label,
                              icon: _category.icon,
                              iconColor: _category.accentColor,
                              onTap: _pickCategory,
                            ),
                            const SizedBox(height: AppSpacing.s16),
                            TextFormField(
                              controller: _documentNumberController,
                              decoration: const InputDecoration(
                                labelText: 'Document number (optional)',
                              ),
                              textInputAction: TextInputAction.done,
                              onEditingComplete: () =>
                                  FocusScope.of(context).unfocus(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s24),
                      const _SectionHeading(
                        icon: Icons.event_outlined,
                        label: 'Important Dates',
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      AppCard(
                        child: Column(
                          children: [
                            _SelectField(
                              label: 'Issue date',
                              value: _issueDate == null
                                  ? 'Not set'
                                  : DateFormat.yMMMd().format(_issueDate!),
                              icon: Icons.calendar_today_outlined,
                              onTap: () => _pickDate(isIssueDate: true),
                              onClear: _issueDate == null
                                  ? null
                                  : () => setState(() => _issueDate = null),
                            ),
                            const SizedBox(height: AppSpacing.s16),
                            _SelectField(
                              label: 'Expiry date',
                              value: _expiryDate == null
                                  ? 'Not set'
                                  : DateFormat.yMMMd().format(_expiryDate!),
                              icon: Icons.event_busy_outlined,
                              onTap: () => _pickDate(isIssueDate: false),
                              onClear: _expiryDate == null
                                  ? null
                                  : () => setState(() => _expiryDate = null),
                            ),
                            const SizedBox(height: AppSpacing.s16),
                            DropdownButtonFormField<int>(
                              initialValue: _reminderDaysBefore,
                              decoration: const InputDecoration(
                                labelText: 'Remind me',
                              ),
                              items: [
                                for (final days in {
                                  ..._reminderPresets,
                                  _reminderDaysBefore,
                                }.toList()..sort())
                                  DropdownMenuItem(
                                    value: days,
                                    child: Text('$days days before'),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _reminderDaysBefore = value);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s24),
                      Row(
                        children: [
                          const Expanded(
                            child: _SectionHeading(
                              icon: Icons.attach_file,
                              label: 'Attachments',
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _scanDocument,
                            icon: const Icon(
                              Icons.document_scanner_outlined,
                              size: 18,
                            ),
                            label: const Text('Scan'),
                          ),
                          TextButton.icon(
                            onPressed: _pickFiles,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add files'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: _attachments.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(AppSpacing.s16),
                                child: Column(
                                  children: [
                                    Text(
                                      'Add files',
                                      style: AppTextStyles.body(
                                        colors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.s4),
                                    Text(
                                      'PDF, JPG, PNG',
                                      style: AppTextStyles.caption(
                                        colors.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                children: [
                                  for (final draft in _attachments)
                                    AttachmentRow(
                                      fileName: draft.fileName,
                                      filePath: draft.filePath,
                                      textColor: colors.textPrimary,
                                      mutedColor: colors.textTertiary,
                                      onRemove: () => _removeAttachment(draft),
                                    ),
                                ],
                              ),
                      ),
                      const SizedBox(height: AppSpacing.s24),
                      const _SectionHeading(
                        icon: Icons.notes_outlined,
                        label: 'Notes',
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      AppCard(
                        child: TextFormField(
                          controller: _notesController,
                          decoration: const InputDecoration(
                            labelText: 'Notes (optional)',
                          ),
                          maxLines: 3,
                          // No textInputAction/onEditingComplete here — this is
                          // multi-line, so the return key should insert a
                          // newline, not close the keyboard. Tap-outside
                          // dismissal (above) covers closing it instead.
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: AppSpacing.s8),
        Text(label, style: AppTextStyles.sectionHeading(colors.textSecondary)),
      ],
    );
  }
}

/// A tappable, input-styled row used for fields whose value comes from a
/// picker (date, category) rather than direct typing.
class _SelectField extends StatelessWidget {
  const _SelectField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.onClear,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: AppRadius.mdRadius,
      child: InkWell(
        borderRadius: AppRadius.mdRadius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdRadius,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor ?? colors.textSecondary),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.caption(colors.textTertiary),
                    ),
                    Text(value, style: AppTextStyles.body(colors.textPrimary)),
                  ],
                ),
              ),
              if (onClear != null)
                IconButton(
                  icon: Icon(Icons.close, size: 18, color: colors.textTertiary),
                  onPressed: onClear,
                )
              else
                Icon(Icons.chevron_right, color: colors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPickerSheet extends StatelessWidget {
  const _CategoryPickerSheet({required this.selected});

  final DocumentCategory selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.8;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.s16),
              Text(
                'Category',
                style: AppTextStyles.cardTitle(colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.s8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: AppSpacing.s16),
                  children: [
                    for (final category in DocumentCategory.values)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: IconBadge(
                          icon: category.icon,
                          color: category.accentColor,
                          size: 36,
                        ),
                        title: Text(
                          category.label,
                          style: AppTextStyles.body(colors.textPrimary),
                        ),
                        trailing: category == selected
                            ? Icon(Icons.check_circle, color: colors.primary)
                            : null,
                        onTap: () => Navigator.of(context).pop(category),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
