import 'package:flutter/material.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/services/settings_service.dart';

import 'support/fake_secure_storage.dart';

void main() {
  setUp(() {
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
  });

  test('theme mode defaults to system when nothing has been saved', () async {
    expect(await SettingsService.instance.getThemeMode(), ThemeMode.system);
  });

  test('setThemeMode persists each choice', () async {
    final settings = SettingsService.instance;

    await settings.setThemeMode(ThemeMode.dark);
    expect(await settings.getThemeMode(), ThemeMode.dark);

    await settings.setThemeMode(ThemeMode.light);
    expect(await settings.getThemeMode(), ThemeMode.light);

    await settings.setThemeMode(ThemeMode.system);
    expect(await settings.getThemeMode(), ThemeMode.system);
  });

  test('migrates a legacy dark/light preference forward', () async {
    await FlutterSecureStoragePlatform.instance.write(
      key: 'veyra.dark_mode',
      value: 'light',
      options: const {},
    );

    expect(await SettingsService.instance.getThemeMode(), ThemeMode.light);
  });

  test('user name round-trips', () async {
    final settings = SettingsService.instance;

    expect(await settings.getUserName(), isNull);

    await settings.setUserName('Abishek');
    expect(await settings.getUserName(), 'Abishek');
  });

  test('reminder time defaults to 9:00 AM when nothing has been saved', () async {
    expect(
      await SettingsService.instance.getReminderTime(),
      const TimeOfDay(hour: 9, minute: 0),
    );
  });

  test('setReminderTime persists the choice', () async {
    final settings = SettingsService.instance;

    await settings.setReminderTime(const TimeOfDay(hour: 20, minute: 45));

    expect(
      await settings.getReminderTime(),
      const TimeOfDay(hour: 20, minute: 45),
    );
  });
}
