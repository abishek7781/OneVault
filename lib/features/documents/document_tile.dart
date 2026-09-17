import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/icon_badge.dart';
import '../../theme/status_colors.dart';
import '../../theme/status_pill.dart';
import 'document_category_labels.dart';
import 'document_view_screen.dart';

/// Shared list row for a document, used by both the Documents list and the
/// Dashboard's expired/expiring-soon sections, so status coloring and
/// navigation stay consistent in one place.
class DocumentTile extends StatelessWidget {
  const DocumentTile(this.document, {super.key});

  final Document document;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final expiry = document.expiryDate;
    final subtitle = expiry == null
        ? 'Expires —'
        : 'Expires ${DateFormat.yMMMd().format(expiry)}';
    final status = expiryStatusOf(document);
    final pillColor = expiryStatusPillColor(context, status);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: IconBadge(
        icon: document.category.icon,
        color: document.category.accentColor,
      ),
      title: Text(
        document.title,
        style: AppTextStyles.cardTitle(colors.textPrimary),
      ),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.secondary(colors.textSecondary),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusPill(label: expiryStatusLabel(document), color: pillColor),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: colors.textTertiary, size: 20),
        ],
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DocumentViewScreen(documentId: document.id),
        ),
      ),
    );
  }
}
