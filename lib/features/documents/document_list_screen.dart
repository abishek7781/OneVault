import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import '../../providers/database_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/icon_badge.dart';
import 'document_category_labels.dart';
import 'document_form_screen.dart';
import 'document_tile.dart';

enum _SortBy { expiry, name }

class DocumentListScreen extends ConsumerStatefulWidget {
  const DocumentListScreen({super.key});

  @override
  ConsumerState<DocumentListScreen> createState() => _DocumentListScreenState();
}

class _DocumentListScreenState extends ConsumerState<DocumentListScreen> {
  DocumentCategory? _selectedCategory;
  _SortBy _sortBy = _SortBy.expiry;

  List<Document> _apply(List<Document> documents) {
    final filtered = _selectedCategory == null
        ? documents
        : documents.where((d) => d.category == _selectedCategory).toList();
    final sorted = [...filtered];
    switch (_sortBy) {
      case _SortBy.expiry:
        sorted.sort((a, b) {
          final ae = a.expiryDate;
          final be = b.expiryDate;
          if (ae == null && be == null) return a.title.compareTo(b.title);
          if (ae == null) return 1;
          if (be == null) return -1;
          return ae.compareTo(be);
        });
      case _SortBy.name:
        sorted.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final documentsAsync = ref.watch(documentListProvider);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents'),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () => showSearch(
              context: context,
              delegate: _DocumentSearchDelegate(
                documentsAsync.valueOrNull ?? const <Document>[],
              ),
            ),
          ),
          PopupMenuButton<_SortBy>(
            icon: const Icon(Icons.more_vert),
            initialValue: _sortBy,
            onSelected: (value) => setState(() => _sortBy = value),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _SortBy.expiry,
                child: Text('Sort by expiry date'),
              ),
              PopupMenuItem(value: _SortBy.name, child: Text('Sort by name')),
            ],
          ),
          const SizedBox(width: AppSpacing.s8),
        ],
      ),
      body: SafeArea(
        child: documentsAsync.when(
          data: (documents) {
            if (documents.isEmpty) return const _EmptyState();
            final needingAttention = documents.where((d) {
              final status = expiryStatusOf(d);
              return status == ExpiryStatus.expired ||
                  status == ExpiryStatus.expiringSoon;
            }).length;
            final shown = _apply(documents);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16,
                    AppSpacing.s4,
                    AppSpacing.s16,
                    0,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${documents.length} document${documents.length == 1 ? '' : 's'} • '
                      '${needingAttention == 0 ? 'All up to date' : '$needingAttention need${needingAttention == 1 ? 's' : ''} attention'}',
                      style: AppTextStyles.secondary(colors.textSecondary),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                _CategoryFilterRow(
                  selected: _selectedCategory,
                  onSelected: (value) =>
                      setState(() => _selectedCategory = value),
                ),
                const SizedBox(height: AppSpacing.s12),
                Expanded(
                  child: shown.isEmpty
                      ? Center(
                          child: Text(
                            'No documents in this category.',
                            style: AppTextStyles.body(colors.textSecondary),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.s32,
                          ),
                          itemCount: shown.length,
                          separatorBuilder: (context, _) => Divider(
                            height: 1,
                            color: colors.border,
                            indent: 16,
                            endIndent: 16,
                          ),
                          itemBuilder: (context, index) =>
                              DocumentTile(shown[index]),
                        ),
                ),
              ],
            );
          },
          loading: () =>
              Center(child: CircularProgressIndicator(color: colors.primary)),
          error: (error, _) => Center(
            child: Text(
              'Error: $error',
              style: AppTextStyles.body(colors.textPrimary),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const DocumentFormScreen())),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _CategoryFilterRow extends StatelessWidget {
  const _CategoryFilterRow({required this.selected, required this.onSelected});

  final DocumentCategory? selected;
  final ValueChanged<DocumentCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        children: [
          _FilterPill(
            label: 'All',
            selected: selected == null,
            onTap: () => onSelected(null),
          ),
          for (final category in DocumentCategory.values)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.s8),
              child: _FilterPill(
                label: category.label,
                selected: selected == category,
                onTap: () => onSelected(category),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: selected ? colors.primary : colors.surface,
      borderRadius: AppRadius.pillRadius,
      child: InkWell(
        borderRadius: AppRadius.pillRadius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s8,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.pillRadius,
            border: Border.all(
              color: selected ? colors.primary : colors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.caption(
              selected ? colors.onPrimary : colors.textSecondary,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _DocumentSearchDelegate extends SearchDelegate<void> {
  _DocumentSearchDelegate(this._documents);

  final List<Document> _documents;

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    icon: const Icon(Icons.arrow_back),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final matches = query.isEmpty
        ? const <Document>[]
        : _documents
              .where((d) => d.title.toLowerCase().contains(query.toLowerCase()))
              .toList();
    if (query.isNotEmpty && matches.isEmpty) {
      return Center(
        child: Text(
          'No documents match "$query".',
          style: AppTextStyles.body(context.colors.textSecondary),
        ),
      );
    }
    return ListView(children: [for (final doc in matches) DocumentTile(doc)]);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBadge(
                icon: Icons.folder_open,
                color: colors.primary,
                size: 56,
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(
                'No documents yet',
                style: AppTextStyles.cardTitle(colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Tap + to add your first document.',
                textAlign: TextAlign.center,
                style: AppTextStyles.secondary(colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
