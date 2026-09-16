import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/features/settings/settings_screen.dart';
import 'package:veyra/providers/settings_providers.dart';

import 'support/fake_secure_storage.dart';

void main() {
  setUp(() {
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
  });

  testWidgets('shows profile, theme toggle, and settings rows', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add your name'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Backup & restore'), findsOneWidget);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.text('Lock now'), findsOneWidget);

    // The list is long enough that "User guide" starts below the fold.
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('User guide'), findsOneWidget);
  });

  testWidgets('tapping User guide opens the guide screen', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // The list is long enough that "User guide" starts below the fold.
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('User guide'));
    await tester.pumpAndSettle();

    expect(find.text('User Guide'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Attachments'), findsOneWidget);
  });

  testWidgets('selecting a theme segment updates the provider', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.system);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(container.read(isDarkModeProvider), isFalse);
  });
}
