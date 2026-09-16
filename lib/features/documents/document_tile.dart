import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import '../../theme/status_colors.dart';
import 'document_category_labels.dart';
import 'document_form_screen.dart';

/// Shared list tile for a document, used by both the document list and the
/// dashboard so status coloring/navigation stay consistent in one place.
///
/// Set [light] when placing this over a dark/gradient background (e.g. the
/// dashboard's glass cards) so title/subtitle/trailing text stays legible.
class DocumentTile extends StatelessWidget {
  const DocumentTile(this.document, {super.key, this.light = false});

  final Document document;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final expiry = document.expiryDate;
    final subtitle = expiry == null
        ? 'No expiry date'
        : 'Expires ${DateFormat.yMMMd().format(expiry)}';
    final status = expiryStatusOf(document);
    final textColor = light ? Colors.white : null;
    final subtitleColor = light ? Colors.white.withValues(alpha: 0.8) : null;

    return ListTile(
      leading: Icon(
        Icons.description_outlined,
        color: expiryStatusColor(context, status) ?? textColor,
      ),
      title: Text(document.title, style: TextStyle(color: textColor)),
      subtitle: Text(subtitle, style: TextStyle(color: subtitleColor)),
      trailing: Text(document.category.label, style: TextStyle(color: subtitleColor)),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DocumentFormScreen(documentId: document.id)),
      ),
    );
  }
}
