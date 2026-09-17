import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/models/expiry_status.dart';

Document _doc({DateTime? expiryDate, int reminderDaysBefore = 30}) {
  final now = DateTime(2026, 1, 1);
  return Document(
    id: 'id',
    title: 'title',
    category: DocumentCategory.other,
    reminderDaysBefore: reminderDaysBefore,
    expiryDate: expiryDate,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  final today = DateTime(2026, 6, 15);

  test('no expiry date is noExpiry', () {
    expect(expiryStatusOf(_doc(), now: today), ExpiryStatus.noExpiry);
  });

  test('expiry date today is expired', () {
    expect(
      expiryStatusOf(_doc(expiryDate: today), now: today),
      ExpiryStatus.expired,
    );
  });

  test('expiry date in the past is expired', () {
    final expiry = today.subtract(const Duration(days: 1));
    expect(
      expiryStatusOf(_doc(expiryDate: expiry), now: today),
      ExpiryStatus.expired,
    );
  });

  test('within reminder window is expiringSoon', () {
    final expiry = today.add(const Duration(days: 10));
    expect(
      expiryStatusOf(
        _doc(expiryDate: expiry, reminderDaysBefore: 30),
        now: today,
      ),
      ExpiryStatus.expiringSoon,
    );
  });

  test('outside reminder window is ok', () {
    final expiry = today.add(const Duration(days: 60));
    expect(
      expiryStatusOf(
        _doc(expiryDate: expiry, reminderDaysBefore: 30),
        now: today,
      ),
      ExpiryStatus.ok,
    );
  });
}
