import 'package:flutter/material.dart';

import '../models/expiry_status.dart';
import 'app_theme.dart';

/// Maps an [ExpiryStatus] to the color used to represent it in the UI, or
/// null for "no special color" (ok/noExpiry). Shared by the document tile
/// and the dashboard so the two never drift apart.
Color? expiryStatusColor(BuildContext context, ExpiryStatus status) {
  final scheme = Theme.of(context).colorScheme;
  return switch (status) {
    ExpiryStatus.expired => scheme.error,
    ExpiryStatus.expiringSoon => AppTheme.warningColor,
    ExpiryStatus.ok || ExpiryStatus.noExpiry => null,
  };
}
