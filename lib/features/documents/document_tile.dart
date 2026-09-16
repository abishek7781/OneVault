import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../models/expiry_status.dart';
import 'document_category_labels.dart';
import 'document_form_screen.dart';

/// Shared list tile for a document, used by both the document list and the
/// dashboard so status coloring/navigation stay consistent in one place.
class DocumentTile extends StatelessWidget {
  const DocumentTile(this.document, {super.key});

  final Document document;

  @override
  Widget build(BuildContext context) {
    final expiry = document.expiryDate;
    final subtitle = expiry == null
        ? 'No expiry date'
        : 'Expires ${DateFormat.yMMMd().format(expiry)}';
    final status = expiryStatusOf(document);

    return ListTile(
      leading: Icon(Icons.description_outlined, color: _statusColor(context, status)),
      title: Text(document.title),
      subtitle: Text(subtitle),
      trailing: Text(document.category.label),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DocumentFormScreen(documentId: document.id)),
      ),
    );
  }

  Color? _statusColor(BuildContext context, ExpiryStatus status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      ExpiryStatus.expired => scheme.error,
      ExpiryStatus.expiringSoon => Colors.orange,
      ExpiryStatus.ok || ExpiryStatus.noExpiry => null,
    };
  }
}
