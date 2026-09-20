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
import '../../theme/shimmer.dart';
import '../../theme/tilt_card.dart';
import '../documents/document_form_screen.dart';
import '../documents/document_scan.dart';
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
          loading: () => const _DashboardSkeleton(),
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

/// Mirrors [_DashboardBody]'s layout (same padding, same card shapes) so
/// the swap to real content, once [documentListProvider] delivers its
/// first value, doesn't jump — just fades the shimmer out in place.
class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s16 + AppSpacing.s40,
          AppSpacing.s16,
          AppSpacing.s32,
        ),
        children: [
          // Greeting header
          const SkeletonBox(width: 90, height: 15),
          const SizedBox(height: AppSpacing.s8),
          const SkeletonBox(width: 170, height: 26),
          const SizedBox(height: AppSpacing.s8),
          const SkeletonBox(width: 240, height: 13),
          const SizedBox(height: AppSpacing.s20),

          // Vault hero
          const SkeletonBox(height: 164, borderRadius: AppRadius.xlRadius),
          const SizedBox(height: AppSpacing.s24),

          // Stat cards
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i != 0) const SizedBox(width: AppSpacing.s12),
                const Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: SkeletonBox(
                      height: double.infinity,
                      borderRadius: AppRadius.lgRadius,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.s24),

          // "Upcoming Expiry" section
          Row(
            children: [
              const SkeletonBox(width: 130, height: 13),
              const Spacer(),
              SkeletonBox(
                width: 50,
                height: 13,
                borderRadius: AppRadius.smRadius,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          const _SkeletonCard(
            child: Column(
              children: [
                _SkeletonTileRow(),
                _SkeletonDivider(),
                _SkeletonTileRow(),
                _SkeletonDivider(),
                _SkeletonTileRow(),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),

          // "Quick Actions" section
          const SkeletonBox(width: 110, height: 13),
          const SizedBox(height: AppSpacing.s8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SkeletonBox(
                  height: 48,
                  borderRadius: AppRadius.mdRadius,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                flex: 2,
                child: SkeletonBox(
                  height: 48,
                  borderRadius: AppRadius.mdRadius,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgRadius,
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }
}

class _SkeletonTileRow extends StatelessWidget {
  const _SkeletonTileRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        children: [
          const SkeletonBox.circle(size: 40),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: MediaQuery.sizeOf(context).width * 0.35),
                const SizedBox(height: AppSpacing.s8),
                const SkeletonBox(width: 90, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonDivider extends StatelessWidget {
  const _SkeletonDivider();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Divider(height: 1, color: colors.border, indent: 16, endIndent: 16);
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

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            // ~1.5cm of breathing room above the greeting so it isn't
            // jammed into the top-left corner right under the status bar.
            AppSpacing.s16 + AppSpacing.s40,
            AppSpacing.s16,
            AppSpacing.s32,
          ),
          children: [
            const _GreetingHeader(),
            const SizedBox(height: AppSpacing.s20),
            const _VaultHero(),
            const SizedBox(height: AppSpacing.s24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    label: 'Expiring',
                    count: expiringSoon.length,
                    color: colors.warning,
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: _StatCard(
                    label: 'Total',
                    count: documents.length,
                    color: colors.primary,
                  ),
                ),
              ],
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
        ),
        Positioned(
          top: AppSpacing.s8,
          right: AppSpacing.s16,
          child: _NotificationBell(
            documents: needsAttention,
            onTap: () => _showNotifications(context, needsAttention),
          ),
        ),
      ],
    );
  }
}

class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader();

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

    // Leaves room on the right for the notification bell, which floats
    // fixed in the screen's top-right corner instead of scrolling with
    // this text (see the Positioned bell in _DashboardBody).
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$_greeting,', style: AppTextStyles.body(colors.textSecondary)),
          if (name != null && name.trim().isNotEmpty)
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    name.trim(),
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.greeting(colors.textPrimary),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                const Text('👋', style: TextStyle(fontSize: 22)),
              ],
            ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Keep your important things safe and never miss a deadline.',
            style: AppTextStyles.secondary(colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// The dashboard's "brand moment" — a dark, layered hero banner. The
/// layered look comes from a handful of large solid shapes painted once by
/// [_HeroBackgroundPainter] (clipped to the card's rounded corners), not
/// from stacked decorative widgets or any blur/glassmorphism.
///
/// Wrapped in [TiltCard] for a pseudo-3D tilt: it follows a finger while
/// dragged, and holds a gentler ambient tilt from the accelerometer the
/// rest of the time.
class _VaultHero extends StatelessWidget {
  const _VaultHero();

  @override
  Widget build(BuildContext context) {
    return TiltCard(
      borderRadius: AppRadius.xlRadius,
      child: SizedBox(
        width: double.infinity,
        child: CustomPaint(
          painter: const _HeroBackgroundPainter(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 164),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s24),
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
                            Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Image.asset(
                    'assets/icon/app_emblem.png',
                    width: 120,
                    height: 120,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the hero card's layered background: a deep-navy-to-blue base plus
/// a small number of large overlapping shapes (a sweeping upper-left arc, a
/// diagonal band, a darker lower-right mass, and a soft top-right glow) at
/// low opacity, giving a sense of depth without glassmorphism or per-shape
/// widgets. Fixed/static — deliberately not derived from the theme's
/// (lighter, for contrast elsewhere) dark-mode primary, and identical in
/// light/dark mode, so this reads as a dark "vault" brand moment regardless
/// of the surrounding theme.
class _HeroBackgroundPainter extends CustomPainter {
  const _HeroBackgroundPainter();

  static const _base0 = Color(0xFF0A1220);
  static const _base1 = Color(0xFF17274A);
  static const _sweepLight = Color(0xFF3763A8);
  static const _bandMid = Color(0xFF1E3E6E);
  static const _massDark = Color(0xFF050A12);
  static const _glow = Color(0xFF5AACF2);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_base0, _base1],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // Layer 1: large soft arc sweeping from the upper-left.
    canvas.drawCircle(
      Offset(size.width * 0.08, -size.height * 0.4),
      size.height * 1.25,
      Paint()..color = _sweepLight.withValues(alpha: 0.24),
    );

    // Layer 2: diagonal band crossing the card.
    final bandPath = Path()
      ..moveTo(-size.width * 0.15, size.height * 0.25)
      ..lineTo(size.width * 0.55, -size.height * 0.5)
      ..lineTo(size.width * 0.9, -size.height * 0.05)
      ..lineTo(size.width * 0.2, size.height * 0.7)
      ..close();
    canvas.drawPath(
      bandPath,
      Paint()..color = _bandMid.withValues(alpha: 0.32),
    );

    // Layer 3: darker overlapping mass, lower-right.
    canvas.drawCircle(
      Offset(size.width * 1.05, size.height * 1.3),
      size.height * 1.05,
      Paint()..color = _massDark.withValues(alpha: 0.34),
    );

    // Layer 4: soft bright glow, upper-right — very subtle.
    canvas.drawCircle(
      Offset(size.width * 0.95, -size.height * 0.2),
      size.height * 0.7,
      Paint()
        ..color = _glow.withValues(alpha: 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36),
    );

    // Layer 5: faint diagonal sheen across the upper portion.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: 0.05), Colors.transparent],
          stops: const [0.0, 0.55],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _HeroBackgroundPainter oldDelegate) => false;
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
            onPressed: () => _scanAndAdd(context),
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Scan'),
          ),
        ),
      ],
    );
  }
}

Future<void> _scanAndAdd(BuildContext context) async {
  final scanned = await captureDocumentScan();
  if (scanned == null || !context.mounted) return;
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => DocumentFormScreen(initialScan: scanned)),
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
    return AspectRatio(
      // Square, not a tall rectangle — width comes from the Expanded
      // parent, height just follows it.
      aspectRatio: 1,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.s12),
        color: color.withValues(alpha: 0.10),
        borderColor: color.withValues(alpha: 0.28),
        // Positioned corners (rather than a Row/Column relying on flex)
        // never overflow, whatever the card's actual size ends up being.
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              child: IconBadge(icon: _iconFor(label), color: color, size: 34),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$count',
                    style: AppTextStyles.statValue(colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    label,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.caption(colors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String label) => switch (label) {
    'Expired' => Icons.error_outline,
    'Expiring' => Icons.schedule_outlined,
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
