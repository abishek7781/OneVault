import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import '../../theme/category_chip.dart';
import '../../theme/glass_theme.dart';
import '../../theme/icon_badge.dart';
import '../../theme/status_colors.dart';
import 'document_category_labels.dart';
import 'document_view_screen.dart';

/// Shared list tile for a document, used by both the document list and the
/// dashboard so status coloring/navigation stay consistent in one place.
///
/// Set [onGlass] when placing this over a [GlassCard]/[AppBackground] so
/// title/subtitle/trailing text uses the current glass color set instead
/// of the default Material text color.
class DocumentTile extends ConsumerWidget {
  const DocumentTile(this.document, {super.key, this.onGlass = false});

  final Document document;
  final bool onGlass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expiry = document.expiryDate;
    final subtitle = expiry == null
        ? 'No expiry date'
        : 'Expires ${DateFormat.yMMMd().format(expiry)}';
    final status = expiryStatusOf(document);

    Color? textColor;
    Color? subtitleColor;
    GlassColors? glassColors;
    if (onGlass) {
      final colors = ref.watch(glassColorsProvider);
      glassColors = colors;
      textColor = colors.text;
      subtitleColor = colors.textMuted;
    }

    final badgeColor = expiryStatusColor(context, status) ??
        textColor ??
        Theme.of(context).colorScheme.primary;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: IconBadge(icon: document.category.icon, color: badgeColor),
      title: Text(
        document.title,
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle, style: TextStyle(color: subtitleColor, fontSize: 12)),
      trailing: glassColors != null
          ? CategoryChip(label: document.category.label, colors: glassColors)
          : Text(document.category.label, style: TextStyle(color: subtitleColor)),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DocumentViewScreen(documentId: document.id)),
      ),
    );
  }
}
