import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/text_scale_option.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Applies app-wide (not just this screen) via `main.dart`'s
/// `MaterialApp.builder`, which multiplies this scale onto the system's
/// own accessibility text-scale setting.
class TextSizeScreen extends ConsumerWidget {
  const TextSizeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final selected = ref.watch(textScaleProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Text Size')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s16),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < TextScaleOption.values.length; i++) ...[
                    if (i != 0)
                      Divider(
                        height: 1,
                        color: colors.border,
                        indent: 16,
                        endIndent: 16,
                      ),
                    _OptionRow(
                      option: TextScaleOption.values[i],
                      selected: TextScaleOption.values[i] == selected,
                      onTap: () async {
                        final option = TextScaleOption.values[i];
                        ref.read(textScaleProvider.notifier).state = option;
                        await ref
                            .read(settingsServiceProvider)
                            .setTextScale(option);
                      },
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

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final TextScaleOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListTile(
      title: Text(
        option.label,
        style: AppTextStyles.body(
          colors.textPrimary,
        ).copyWith(fontSize: 15 * option.scaleFactor),
      ),
      trailing: selected
          ? Icon(Icons.check_circle, color: colors.primary)
          : null,
      onTap: onTap,
    );
  }
}
