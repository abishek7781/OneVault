import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import '../../providers/database_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_background.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_theme.dart';
import '../../theme/icon_badge.dart';
import '../../theme/tap_depth.dart';
import '../documents/document_form_screen.dart';
import '../documents/document_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentsAsync = ref.watch(documentListProvider);
    final colors = ref.watch(glassColorsProvider);
    final documents = documentsAsync.valueOrNull ?? const <Document>[];
    final needsAttention = documents.where((doc) {
      final status = expiryStatusOf(doc);
      return status == ExpiryStatus.expired || status == ExpiryStatus.expiringSoon;
    }).toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.text,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _NotificationBell(
              documents: needsAttention,
              onTap: () => _showNotifications(context, colors, needsAttention),
            ),
          ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: documentsAsync.when(
            data: (documents) => _DashboardBody(documents: documents),
            loading: () => Center(child: CircularProgressIndicator(color: colors.text)),
            error: (error, _) => Center(
              child: Text('Error: $error', style: TextStyle(color: colors.text)),
            ),
          ),
        ),
      ),
    );
  }
}

void _showNotifications(BuildContext context, GlassColors colors, List<Document> items) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          constraints: const BoxConstraints(maxHeight: 480),
          decoration: BoxDecoration(
            gradient: colors.gradient,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.notifications, color: colors.text),
                    const SizedBox(width: 8),
                    Text(
                      'Notifications',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No notifications right now.',
                      style: TextStyle(color: colors.textMuted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final doc in items) DocumentTile(doc, onGlass: true),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.documents, required this.onTap});

  final List<Document> documents;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined),
          if (documents.isNotEmpty)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.documents});

  final List<Document> documents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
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
                icon: Icons.error_outline,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Expiring soon',
                count: expiringSoon.length,
                color: AppTheme.warningColor,
                icon: Icons.schedule_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Total',
                count: documents.length,
                color: Theme.of(context).colorScheme.primary,
                icon: Icons.folder_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (documents.isEmpty)
          const _EmptyDashboard()
        else if (expired.isEmpty && expiringSoon.isEmpty)
          GlassCard(
            child: Center(
              child: Text(
                'Nothing expiring soon. You\'re all caught up.',
                style: TextStyle(color: colors.text),
              ),
            ),
          )
        else ...[
          if (expired.isNotEmpty) ...[
            const _SectionHeader('Expired', icon: Icons.error_outline),
            const SizedBox(height: 8),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final doc in expired) DocumentTile(doc, onGlass: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (expiringSoon.isNotEmpty) ...[
            const _SectionHeader('Expiring soon', icon: Icons.schedule_outlined),
            const SizedBox(height: 8),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final doc in expiringSoon) DocumentTile(doc, onGlass: true),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _GreetingCard extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    final name = ref.watch(userNameProvider);
    final greeting = name == null || name.trim().isEmpty ? _greeting : '$_greeting, ${name.trim()}';

    return GlassCard(
      glowColor: Colors.amber,
      child: Row(
        children: [
          IconBadge(icon: Icons.wb_sunny_outlined, color: Colors.amber, size: 48),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(color: colors.text, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat.yMMMMEEEEd().format(DateTime.now()),
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Text(_summary, style: TextStyle(color: colors.text)),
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
    final colors = ref.watch(glassColorsProvider);
    return TapDepth(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const DocumentFormScreen()),
      ),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 14),
        glowColor: const Color(0xFF2DD4BF),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_circle_outline, color: Color(0xFF2DD4BF)),
            const SizedBox(width: 8),
            Text(
              'Add document',
              style: TextStyle(color: colors.text, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends ConsumerWidget {
  const _StatCard({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  final String label;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      glowColor: color,
      child: Column(
        children: [
          IconBadge(icon: icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: colors.text, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends ConsumerWidget {
  const _SectionHeader(this.title, {required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    return Row(
      children: [
        Icon(icon, size: 18, color: colors.text),
        const SizedBox(width: 8),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            color: colors.text,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _EmptyDashboard extends ConsumerWidget {
  const _EmptyDashboard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(glassColorsProvider);
    return GlassCard(
      child: Column(
        children: [
          IconBadge(icon: Icons.folder_open, color: colors.text, size: 56),
          const SizedBox(height: 16),
          Text(
            'No documents yet',
            style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first document to see it here.',
            style: TextStyle(color: colors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DocumentFormScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add document'),
          ),
        ],
      ),
    );
  }
}
