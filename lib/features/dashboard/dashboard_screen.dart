import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import '../../providers/database_providers.dart';
import '../../providers/home_tab_provider.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/icon_badge.dart';
import '../documents/document_form_screen.dart';
import '../documents/document_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentsAsync = ref.watch(documentListProvider);
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: documentsAsync.when(
          data: (documents) => _DashboardBody(documents: documents),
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
    );
  }
}

void _showNotifications(BuildContext context, List<Document> items) {
  final colors = context.colors;
  showModalBottomSheet<void>(
    context: context,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.notifications_outlined, color: colors.textPrimary),
                  const SizedBox(width: AppSpacing.s8),
                  Text(
                    'Notifications',
                    style: AppTextStyles.cardTitle(colors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
                  child: Text(
                    'No notifications right now.',
                    style: AppTextStyles.body(colors.textSecondary),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [for (final doc in items) DocumentTile(doc)],
                  ),
                ),
            ],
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
                decoration: BoxDecoration(
                  color: context.colors.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colors.surface, width: 1.5),
                ),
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
    final colors = context.colors;
    final expired = <Document>[];
    final expiringSoon = <Document>[];
    final upcoming = <Document>[];
    for (final doc in documents) {
      switch (expiryStatusOf(doc)) {
        case ExpiryStatus.expired:
          expired.add(doc);
          upcoming.add(doc);
        case ExpiryStatus.expiringSoon:
          expiringSoon.add(doc);
          upcoming.add(doc);
        case ExpiryStatus.ok:
          upcoming.add(doc);
        case ExpiryStatus.noExpiry:
          break;
      }
    }
    upcoming.sort((a, b) => a.expiryDate!.compareTo(b.expiryDate!));
    final preview = upcoming.take(4).toList();
    final needsAttention = [...expired, ...expiringSoon];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s32,
      ),
      children: [
        _GreetingHeader(needsAttention: needsAttention),
        const SizedBox(height: AppSpacing.s20),
        const _VaultHero(),
        const SizedBox(height: AppSpacing.s24),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Expired',
                  count: expired.length,
                  color: colors.error,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _StatCard(
                  label: 'Expiring Soon',
                  count: expiringSoon.length,
                  color: colors.warning,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _StatCard(
                  label: 'Total Documents',
                  count: documents.length,
                  color: colors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        _SectionHeader(
          'Upcoming Expiry',
          trailing: documents.isEmpty
              ? null
              : TextButton(
                  onPressed: () =>
                      ref.read(homeTabIndexProvider.notifier).state = 1,
                  child: const Text('View all'),
                ),
        ),
        const SizedBox(height: AppSpacing.s8),
        if (documents.isEmpty)
          const _EmptyDashboard()
        else if (preview.isEmpty)
          AppCard(
            child: Text(
              "Nothing expiring soon. You're all caught up.",
              style: AppTextStyles.body(colors.textSecondary),
            ),
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < preview.length; i++) ...[
                  DocumentTile(preview[i]),
                  if (i != preview.length - 1)
                    Divider(
                      height: 1,
                      color: colors.border,
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.s24),
        _SectionHeader('Quick Actions'),
        const SizedBox(height: AppSpacing.s8),
        const _QuickActions(),
      ],
    );
  }
}

class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader({required this.needsAttention});

  final List<Document> needsAttention;

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final name = ref.watch(userNameProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$_greeting,',
                style: AppTextStyles.body(colors.textSecondary),
              ),
              if (name != null && name.trim().isNotEmpty)
                Text(
                  name.trim(),
                  style: AppTextStyles.greeting(colors.textPrimary),
                ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Keep your important things safe and never miss a deadline.',
                style: AppTextStyles.secondary(colors.textSecondary),
              ),
            ],
          ),
        ),
        _NotificationBell(
          documents: needsAttention,
          onTap: () => _showNotifications(context, needsAttention),
        ),
      ],
    );
  }
}

class _VaultHero extends StatelessWidget {
  const _VaultHero();

  // Fixed — deliberately not derived from the theme's (lighter, for
  // contrast elsewhere) dark-mode primary. This card is meant to read as
  // a deep, dark "vault" brand moment in both themes, not shift with them.
  static const _gradientStart = Color(0xFF0B1526);
  static const _gradientEnd = Color(0xFF1B3660);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s24),
      constraints: const BoxConstraints(minHeight: 148),
      decoration: const BoxDecoration(
        borderRadius: AppRadius.xlRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Your Personal Vault',
                  style: AppTextStyles.cardTitle(
                    Colors.white,
                  ).copyWith(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Store. Track. Be Reminded.',
                  style: AppTextStyles.secondary(
                    Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          Image.asset('assets/icon/app_icon.png', width: 64, height: 64),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DocumentFormScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Add Document'),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          flex: 2,
          child: OutlinedButton.icon(
            onPressed: () => _showComingSoon(context),
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Scan'),
          ),
        ),
      ],
    );
  }
}

void _showComingSoon(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.document_scanner_outlined),
      title: const Text('Coming soon'),
      content: const Text(
        'Document scanning isn\'t available yet — check back in a future update.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      color: color.withValues(alpha: 0.10),
      borderColor: color.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: _iconFor(label), color: color, size: 30),
          const SizedBox(height: AppSpacing.s12),
          Text('$count', style: AppTextStyles.statValue(colors.textPrimary)),
          const SizedBox(height: AppSpacing.s4),
          Text(label, style: AppTextStyles.caption(colors.textSecondary)),
        ],
      ),
    );
  }

  IconData _iconFor(String label) => switch (label) {
    'Expired' => Icons.error_outline,
    'Expiring Soon' => Icons.schedule_outlined,
    _ => Icons.folder_outlined,
  };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.sectionHeading(colors.textSecondary),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        children: [
          IconBadge(icon: Icons.folder_open, color: colors.primary, size: 56),
          const SizedBox(height: AppSpacing.s16),
          Text(
            'No documents yet',
            style: AppTextStyles.cardTitle(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Add your first document to see it here.',
            style: AppTextStyles.secondary(colors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.s16),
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
