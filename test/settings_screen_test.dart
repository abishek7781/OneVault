import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/features/settings/settings_screen.dart';
import 'package:veyra/providers/lock_providers.dart';
import 'package:veyra/providers/settings_providers.dart';
import 'package:veyra/theme/app_theme.dart';

import 'support/fake_local_auth.dart';
import 'support/fake_secure_storage.dart';

Widget _wrap(ProviderContainer container) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(theme: AppTheme.light(), home: const SettingsScreen()),
  );
}

/// Scrolls the Settings list until [finder] is built and on-screen. Plain
/// `ensureVisible` only works on elements already mounted, but the list is
/// long enough (in the default 800x600 test surface) that rows far down
/// it are outside the sliver's cache extent and haven't been built yet.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(
    finder,
    find.byType(ListView),
    const Offset(0, -250),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
    LocalAuthPlatform.instance = FakeLocalAuth();
  });

  testWidgets('shows profile, sections, and settings rows', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Add your name'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Text size'), findsOneWidget);
    expect(find.text('Backup & Restore'), findsOneWidget);
    expect(find.text('Change PIN'), findsOneWidget);
    await _scrollTo(tester, find.text('Auto Lock'));
    expect(find.text('Auto Lock'), findsOneWidget);

    await _scrollTo(tester, find.text('Language'));
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Default Document Category'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);

    await _scrollTo(tester, find.text('Lock OneVault'));
    expect(find.text('App Version'), findsOneWidget);
    expect(find.text('Rate OneVault'), findsOneWidget);
    expect(find.text('Send Feedback'), findsOneWidget);
    expect(find.text('Lock OneVault'), findsOneWidget);
  });

  testWidgets('selecting a theme segment updates the provider', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.system);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(container.read(isDarkModeProvider), isFalse);
  });

  testWidgets(
    'navigating to About and tapping User guide opens the guide screen',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(_wrap(container));
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.text('App Version'));
      await tester.tap(find.text('App Version'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('User guide'));
      await tester.pumpAndSettle();

      expect(find.text('User Guide'), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Attachments'), findsOneWidget);
    },
  );

  testWidgets('changing text size persists the selection', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Text size'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Large'), findsOneWidget);
  });

  testWidgets('changing auto-lock persists the selection', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.text('Auto Lock'));
    await tester.tap(find.text('Auto Lock'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('After 5 minutes'));
    await tester.pumpAndSettle();

    expect(container.read(autoLockMinutesProvider), 5);
  });

  testWidgets('changing default document category persists the selection', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.text('Default Document Category'));
    await tester.tap(find.text('Default Document Category'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Passport'));
    await tester.pumpAndSettle();

    expect(container.read(defaultCategoryProvider), DocumentCategory.passport);
  });

  testWidgets('toggling biometrics updates the provider when supported', (
    tester,
  ) async {
    LocalAuthPlatform.instance = FakeLocalAuth(supported: true);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(container.read(biometricsEnabledProvider), isTrue);

    await _scrollTo(tester, find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(container.read(biometricsEnabledProvider), isFalse);
  });

  testWidgets('Lock OneVault locks the app', (tester) async {
    final container = ProviderContainer(
      overrides: [isUnlockedProvider.overrideWith((ref) => true)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.text('Lock OneVault'));
    await tester.tap(find.text('Lock OneVault'));
    await tester.pumpAndSettle();

    expect(container.read(isUnlockedProvider), isFalse);
  });

  testWidgets('editing the profile persists name and email', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add your name'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Abishek');
    await tester.enterText(
      find.widgetWithText(TextField, 'Email (optional)'),
      'abishek@example.com',
    );
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(container.read(userNameProvider), 'Abishek');
    expect(container.read(userEmailProvider), 'abishek@example.com');
    expect(find.text('Abishek'), findsOneWidget);
  });
}
