import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/database_providers.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_theme.dart';
import '../../theme/icon_badge.dart';
import 'document_form_screen.dart';
import 'document_tile.dart';

class DocumentListScreen extends ConsumerWidget {
  const DocumentListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentsAsync = ref.watch(documentListProvider);
    final colors = ref.watch(glassColorsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Documents'),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
      ),
      body: AppBackground(
        child: SafeArea(
          child: documentsAsync.when(
            data: (documents) {
              if (documents.isEmpty) {
                return const _EmptyState();
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GlassCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < documents.length; i++) ...[
                          DocumentTile(documents[i], onGlass: true),
                          if (i != documents.length - 1)
                            Divider(height: 1, color: colors.cardBorder, indent: 16, endIndent: 16),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
            loading: () => Center(child: CircularProgressIndicator(color: colors.text)),
            error: (error, _) => Center(
              child: Text('Error: $error', style: TextStyle(color: colors.text)),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const DocumentFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _EmptyState extends ConsumerWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBadge(icon: Icons.folder_open, color: colors.text, size: 56),
              const SizedBox(height: 16),
              Text(
                'No documents yet',
                style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap + to add your first document.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
