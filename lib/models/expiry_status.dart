import '../data/database.dart';

/// Where a document stands relative to its expiry date and its own
/// reminder window (`reminderDaysBefore`).
enum ExpiryStatus { noExpiry, expired, expiringSoon, ok }

ExpiryStatus expiryStatusOf(Document document, {DateTime? now}) {
  final expiry = document.expiryDate;
  if (expiry == null) return ExpiryStatus.noExpiry;

  final today = _dateOnly(now ?? DateTime.now());
  final expiryDate = _dateOnly(expiry);

  if (!expiryDate.isAfter(today)) return ExpiryStatus.expired;

  final reminderFrom = expiryDate.subtract(
    Duration(days: document.reminderDaysBefore),
  );
  if (!today.isBefore(reminderFrom)) return ExpiryStatus.expiringSoon;

  return ExpiryStatus.ok;
}

DateTime _dateOnly(DateTime dateTime) =>
    DateTime(dateTime.year, dateTime.month, dateTime.day);
