import 'package:flutter/material.dart';

import '../data/database.dart';
import '../models/expiry_status.dart';
import 'app_colors.dart';

/// Maps an [ExpiryStatus] to the color used to represent it in the UI, or
/// null for "no special color" (ok/noExpiry). Shared by the document tile
/// and the dashboard so the two never drift apart.
Color? expiryStatusColor(BuildContext context, ExpiryStatus status) {
  final colors = context.colors;
  return switch (status) {
    ExpiryStatus.expired => colors.error,
    ExpiryStatus.expiringSoon => colors.warning,
    ExpiryStatus.ok || ExpiryStatus.noExpiry => null,
  };
}

/// The color for a document's status pill (see `StatusPill`) — unlike
/// [expiryStatusColor], this always returns a color (ok/noExpiry get their
/// own, rather than "no special color"), since the pill always shows text.
Color expiryStatusPillColor(BuildContext context, ExpiryStatus status) {
  final colors = context.colors;
  return switch (status) {
    ExpiryStatus.expired => colors.error,
    ExpiryStatus.expiringSoon => colors.warning,
    ExpiryStatus.ok => colors.primary,
    ExpiryStatus.noExpiry => colors.success,
  };
}

/// The short label for a document's status pill: "Expired", "N days left",
/// or "Valid" for a document with no expiry date at all.
String expiryStatusLabel(Document document) {
  final status = expiryStatusOf(document);
  switch (status) {
    case ExpiryStatus.expired:
      return 'Expired';
    case ExpiryStatus.noExpiry:
      return 'Valid';
    case ExpiryStatus.expiringSoon:
    case ExpiryStatus.ok:
      final days = _daysUntil(document.expiryDate!);
      return '$days day${days == 1 ? '' : 's'} left';
  }
}

int _daysUntil(DateTime expiry) {
  final today = DateTime.now();
  final todayDateOnly = DateTime(today.year, today.month, today.day);
  final expiryDateOnly = DateTime(expiry.year, expiry.month, expiry.day);
  return expiryDateOnly.difference(todayDateOnly).inDays;
}
