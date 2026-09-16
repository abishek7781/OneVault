import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import '../../providers/database_providers.dart';
import '../../providers/home_tab_provider.dart';
import '../../theme/app_background.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass_card.dart';
import '../../theme/tap_depth.dart';
import '../documents/document_form_screen.dart';
import '../documents/document_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentsAsync = ref.watch(documentListProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Veyra'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: AppBackground(
        child: SafeArea(
          child: documentsAsync.when(
            data: (documents) => _DashboardBody(documents: documents),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Text('Error: $error', style: const TextStyle(color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.documents});

  final List<Document> documents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expired = <Document>[];
    final expiringSoon = <Document>[];
    for (final doc in documents) {
      switch (expiryStatusOf(doc)) {
        case ExpiryStatus.expired:
          expired.add(doc);
        case ExpiryStatus.expiringSoon:
          expiringSoon.add(doc);
        case ExpiryStatus.ok:
        case ExpiryStatus.noExpiry:
          break;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _GreetingCard(documents: documents, expired: expired, expiringSoon: expiringSoon),
        const SizedBox(height: 16),
        _QuickActions(),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Expired',
                count: expired.length,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Expiring soon',
                count: expiringSoon.length,
                color: AppTheme.warningColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Total',
                count: documents.length,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (documents.isEmpty)
          const _EmptyDashboard()
        else if (expired.isEmpty && expiringSoon.isEmpty)
          const GlassCard(
            child: Center(
              child: Text('Nothing expiring soon. You\'re all caught up.'),
            ),
          )
        else ...[
          if (expired.isNotEmpty) ...[
            const _SectionHeader('Expired'),
            const SizedBox(height: 8),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final doc in expired) DocumentTile(doc, light: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (expiringSoon.isNotEmpty) ...[
            const _SectionHeader('Expiring soon'),
            const SizedBox(height: 8),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final doc in expiringSoon) DocumentTile(doc, light: true),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({
    required this.documents,
    required this.expired,
    required this.expiringSoon,
  });

  final List<Document> documents;
  final List<Document> expired;
  final List<Document> expiringSoon;

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get _summary {
    if (documents.isEmpty) return 'Add your first document to get started.';
    if (expired.isNotEmpty) {
      return '${expired.length} document${expired.length == 1 ? '' : 's'} need${expired.length == 1 ? 's' : ''} your attention.';
    }
    if (expiringSoon.isNotEmpty) {
      return '${expiringSoon.length} document${expiringSoon.length == 1 ? '' : 's'} expiring soon.';
    }
    return 'Everything is up to date.';
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.2),
            ),
            child: const Icon(Icons.wb_sunny_outlined, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat.yMMMMEEEEd().format(DateTime.now()),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                ),
                const SizedBox(height: 8),
                Text(_summary, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: TapDepth(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DocumentFormScreen()),
            ),
            child: const GlassCard(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  Icon(Icons.add_circle_outline, color: Colors.white),
                  SizedBox(height: 6),
                  Text('Add document', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TapDepth(
            onTap: () => ref.read(homeTabIndexProvider.notifier).state = 2,
            child: const GlassCard(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  Icon(Icons.backup_outlined, color: Colors.white),
                  SizedBox(height: 6),
                  Text('Back up', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.count, required this.color});

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          const Icon(Icons.folder_open, size: 48, color: Colors.white),
          const SizedBox(height: 16),
          const Text(
            'No documents yet',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'Add a document from the Documents tab to see it here.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
