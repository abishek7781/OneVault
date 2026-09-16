import 'package:flutter/material.dart';

import '../../data/database.dart';

extension DocumentCategoryLabel on DocumentCategory {
  String get label => switch (this) {
        DocumentCategory.passport => 'Passport',
        DocumentCategory.nationalId => 'National ID',
        DocumentCategory.visa => 'Visa',
        DocumentCategory.drivingLicense => 'Driving License',
        DocumentCategory.insurance => 'Insurance',
        DocumentCategory.warranty => 'Warranty',
        DocumentCategory.subscription => 'Subscription',
        DocumentCategory.other => 'Other',
      };

  IconData get icon => switch (this) {
        DocumentCategory.passport => Icons.flight_takeoff,
        DocumentCategory.nationalId => Icons.badge_outlined,
        DocumentCategory.visa => Icons.travel_explore,
        DocumentCategory.drivingLicense => Icons.directions_car_outlined,
        DocumentCategory.insurance => Icons.health_and_safety_outlined,
        DocumentCategory.warranty => Icons.verified_outlined,
        DocumentCategory.subscription => Icons.autorenew,
        DocumentCategory.other => Icons.description_outlined,
      };

  /// A small, fixed set of curated pastel accents — one per category, the
  /// same in light and dark mode — used to tint a document's icon badge.
  /// Deliberately not status-driven (expiry status has its own pill/color
  /// elsewhere): this is purely so a scanning list of mixed document types
  /// has some restrained visual variety, the way a folder-color system
  /// would, rather than every row looking identical.
  Color get accentColor => switch (this) {
        DocumentCategory.passport => const Color(0xFFCB5B77),
        DocumentCategory.nationalId => const Color(0xFFD98A3D),
        DocumentCategory.visa => const Color(0xFF2E9E93),
        DocumentCategory.drivingLicense => const Color(0xFFC98A2C),
        DocumentCategory.insurance => const Color(0xFFCB5555),
        DocumentCategory.warranty => const Color(0xFF3F9C63),
        DocumentCategory.subscription => const Color(0xFF7C6FD1),
        DocumentCategory.other => const Color(0xFF6B7688),
      };
}
