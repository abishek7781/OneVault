import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/database.dart';

/// Schedules/cancels local "document is expiring" reminders, delivered at
/// the user's configured time of day (Settings → Reminders → Reminder
/// time). Two parts per document, both re-derived from scratch on every
/// call (see [scheduleReminder]):
///
///  * A one-time "heads up" notification exactly `reminderDaysBefore` days
///    before `expiryDate` — the original single-reminder behavior.
///  * A daily-repeating "still expiring" notification for the
///    [_dailyRepeatWindowDays] immediately before `expiryDate`, so the
///    reminder actually repeats at the configured time as requested,
///    rather than firing once and going quiet.
///
/// The daily window is capped (not "every day from reminderDaysBefore",
/// which can be up to 90) because iOS caps an app at 64 pending local
/// notifications *total*, across every document — see DECISIONS.md for the
/// full reasoning. Each individual notification here is one real scheduled
/// occurrence (not a recurring-via-`matchDateTimeComponents` slot), since
/// that API can only express "repeat forever starting from the next
/// occurrence of this time", not "start repeating on a specific future
/// date", which is what a reminder window needs.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  /// How many days before expiry the reminder repeats daily, in addition
  /// to the one-time heads-up at `reminderDaysBefore`.
  static const _dailyRepeatWindowDays = 14;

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

  Future<void> scheduleReminder(
    Document document,
    TimeOfDay reminderTime,
  ) async {
    await cancelReminder(document.id);

    final expiry = document.expiryDate;
    if (expiry == null) return;

    final expiryDay = DateTime(expiry.year, expiry.month, expiry.day);
    final headsUpDay = expiryDay.subtract(
      Duration(days: document.reminderDaysBefore),
    );
    final dailyWindowStart = expiryDay.subtract(
      const Duration(days: _dailyRepeatWindowDays),
    );
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);

    // The one-time heads-up, only if it lands before the daily window
    // takes over (otherwise the daily window already covers that day).
    if (headsUpDay.isBefore(dailyWindowStart) &&
        !headsUpDay.isBefore(todayDay)) {
      await _scheduleAt(
        _headsUpNotificationId(document.id),
        document,
        expiry,
        headsUpDay,
        reminderTime,
      );
    }

    // Daily reminders for the window immediately before expiry, skipping
    // any days already in the past.
    var day = dailyWindowStart.isBefore(todayDay) ? todayDay : dailyWindowStart;
    var offset = 0;
    while (!day.isAfter(expiryDay) && offset < _dailyRepeatWindowDays + 1) {
      await _scheduleAt(
        _dailyNotificationId(document.id, offset),
        document,
        expiry,
        day,
        reminderTime,
      );
      day = day.add(const Duration(days: 1));
      offset++;
    }
  }

  Future<void> _scheduleAt(
    int id,
    Document document,
    DateTime expiry,
    DateTime day,
    TimeOfDay reminderTime,
  ) {
    final scheduledAt = DateTime(
      day.year,
      day.month,
      day.day,
    ).add(Duration(hours: reminderTime.hour, minutes: reminderTime.minute));

    return _plugin.zonedSchedule(
      id,
      '${document.title} is expiring soon',
      'Expires ${_formatDate(expiry)}',
      tz.TZDateTime.from(scheduledAt, tz.local),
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

  /// Re-schedules every document's reminders — used when the user changes
  /// the reminder time in Settings, since already-scheduled notifications
  /// don't retroactively pick up a new time on their own.
  Future<void> rescheduleAll(
    List<Document> documents,
    TimeOfDay reminderTime,
  ) async {
    for (final document in documents) {
      await scheduleReminder(document, reminderTime);
    }
  }

  Future<void> cancelReminder(String documentId) async {
    await _plugin.cancel(_headsUpNotificationId(documentId));
    for (var offset = 0; offset < _dailyRepeatWindowDays + 1; offset++) {
      await _plugin.cancel(_dailyNotificationId(documentId, offset));
    }
  }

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

  /// One document maps to up to `_dailyRepeatWindowDays + 2` distinct
  /// notification IDs (1 heads-up + up to 15 daily slots) — reserve the
  /// low 4 bits of a 28-bit space per document so they never collide
  /// between documents, while staying well within Android/iOS's signed
  /// 32-bit notification ID range.
  int _baseNotificationId(String documentId) =>
      (documentId.hashCode & 0x07FFFFFF) << 4;

  int _headsUpNotificationId(String documentId) =>
      _baseNotificationId(documentId);

  int _dailyNotificationId(String documentId, int offset) =>
      _baseNotificationId(documentId) + 1 + offset;

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
