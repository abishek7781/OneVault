import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

enum StoreOpenResult { opened, unavailable, failed }

enum FeedbackOpenResult { opened, noMailClient, failed }

/// Opens the platform app store listing (for rating) or a pre-filled
/// feedback email — both best-effort, both handled gracefully when
/// unavailable rather than crashing or silently doing nothing. OneVault
/// isn't published yet, so the store listing is genuinely absent on iOS
/// (no App Store ID configured); Android at least resolves to the real
/// package name once published.
class StoreService {
  StoreService._();
  static final StoreService instance = StoreService._();

  Future<StoreOpenResult> openStoreListing() async {
    final Uri? uri;
    if (AppConfig.isAndroid) {
      uri = Uri.parse('market://details?id=${AppConfig.androidPackageName}');
    } else if (AppConfig.isIOS && AppConfig.iosAppStoreId.isNotEmpty) {
      uri = Uri.parse(
        'itms-apps://itunes.apple.com/app/id${AppConfig.iosAppStoreId}',
      );
    } else {
      uri = null;
    }
    if (uri == null) return StoreOpenResult.unavailable;

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      return launched ? StoreOpenResult.opened : StoreOpenResult.unavailable;
    } catch (_) {
      return StoreOpenResult.failed;
    }
  }

  Future<FeedbackOpenResult> sendFeedback({required String appVersion}) async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppConfig.supportEmail,
      query:
          'subject=${Uri.encodeComponent('OneVault Feedback (v$appVersion)')}'
          '&body=${Uri.encodeComponent('\n\n---\nOneVault v$appVersion')}',
    );
    try {
      final launched = await launchUrl(uri);
      return launched
          ? FeedbackOpenResult.opened
          : FeedbackOpenResult.noMailClient;
    } catch (_) {
      return FeedbackOpenResult.failed;
    }
  }
}
