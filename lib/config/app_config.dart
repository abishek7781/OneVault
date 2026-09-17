import 'dart:io';

/// Small, centralized set of values that only make sense once OneVault is
/// actually published/configured for a real store listing and support
/// inbox. Kept here (not scattered inline) so they're easy to fill in
/// later without hunting through the Settings screen.
class AppConfig {
  AppConfig._();

  /// Empty until OneVault has a real App Store listing — see
  /// `StoreService.openStoreListing` for how an empty value is handled.
  static const iosAppStoreId = '';

  /// Matches the real Android `applicationId` (see
  /// android/app/build.gradle.kts) — a Play Store URL for this ID resolves
  /// once the app is actually published, and fails gracefully (handled by
  /// `StoreService`) until then.
  static const androidPackageName = 'com.veyra.veyra';

  /// Placeholder support inbox for the "Send Feedback" mail composer.
  /// Replace with a real monitored address before shipping.
  static const supportEmail = 'support@onevault.app';

  static bool get isAndroid => Platform.isAndroid;
  static bool get isIOS => Platform.isIOS;
}
