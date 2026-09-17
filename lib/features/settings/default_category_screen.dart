import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/icon_badge.dart';
import '../documents/document_category_labels.dart';

class DefaultCategoryScreen extends ConsumerWidget {
  const DefaultCategoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final selected = ref.watch(defaultCategoryProvider);

    Future<void> select(DocumentCategory? category) async {
      ref.read(defaultCategoryProvider.notifier).state = category;
      await ref.read(settingsServiceProvider).setDefaultCategory(category);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Default Document Category')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: IconBadge(
                      icon: Icons.block,
                      color: colors.textTertiary,
                      size: 36,
                    ),
                    title: Text(
                      'None',
                      style: AppTextStyles.body(colors.textPrimary),
                    ),
                    trailing: selected == null
                        ? Icon(Icons.check_circle, color: colors.primary)
                        : null,
                    onTap: () => select(null),
                  ),
                  for (final category in DocumentCategory.values) ...[
                    Divider(
                      height: 1,
                      color: colors.border,
                      indent: 16,
                      endIndent: 16,
                    ),
                    ListTile(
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
                      onTap: () => select(category),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
