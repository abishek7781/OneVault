import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/database.dart';

/// Schedules/cancels local "document is expiring" reminders. One reminder
/// per document, fired `reminderDaysBefore` days before `expiryDate` at
/// 9am local time.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final localTimezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTimezone.identifier));
    } catch (_) {
      // Local timezone couldn't be resolved (e.g. unsupported platform);
      // fall back to the `timezone` package's UTC default.
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      macOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    await _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    _initialized = true;
  }

  Future<void> scheduleReminder(Document document) async {
    final id = _notificationId(document.id);
    await _plugin.cancel(id);

    final expiry = document.expiryDate;
    if (expiry == null) return;

    final reminderDate = DateTime(expiry.year, expiry.month, expiry.day)
        .subtract(Duration(days: document.reminderDaysBefore))
        .add(const Duration(hours: 9));
    if (reminderDate.isBefore(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id,
      '${document.title} is expiring soon',
      'Expires ${_formatDate(expiry)}',
      tz.TZDateTime.from(reminderDate, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'document_expiry',
          'Document expiry reminders',
          importance: Importance.defaultImportance,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelReminder(String documentId) =>
      _plugin.cancel(_notificationId(documentId));

  /// Whether the OS currently allows this app to show notifications.
  /// `null` means the platform doesn't expose a way to ask (e.g. Windows/
  /// Linux) — treated as "assume enabled" by callers, since there's
  /// nothing actionable to tell the user in that case.
  Future<bool?> areNotificationsEnabled() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) return android.areNotificationsEnabled();

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) return (await ios.checkPermissions())?.isEnabled;

    final macos = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (macos != null) return (await macos.checkPermissions())?.isEnabled;

    return null;
  }

  int _notificationId(String documentId) => documentId.hashCode & 0x7fffffff;

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
