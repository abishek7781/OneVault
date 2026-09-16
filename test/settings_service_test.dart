import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/services/settings_service.dart';

import 'support/fake_secure_storage.dart';

void main() {
  setUp(() {
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
  });

  test('dark mode defaults to true when nothing has been saved', () async {
    expect(await SettingsService.instance.isDarkMode(), isTrue);
  });

  test('setDarkMode persists the choice', () async {
    final settings = SettingsService.instance;

    await settings.setDarkMode(false);
    expect(await settings.isDarkMode(), isFalse);

    await settings.setDarkMode(true);
    expect(await settings.isDarkMode(), isTrue);
  });

  test('user name round-trips', () async {
    final settings = SettingsService.instance;

    expect(await settings.getUserName(), isNull);

    await settings.setUserName('Abishek');
    expect(await settings.getUserName(), 'Abishek');
  });
}
