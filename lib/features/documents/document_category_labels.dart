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
}
