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
}
