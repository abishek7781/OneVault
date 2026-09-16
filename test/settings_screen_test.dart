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
    expect(find.text('Dark mode'), findsOneWidget);
    expect(find.text('Backup & restore'), findsOneWidget);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.text('Lock now'), findsOneWidget);
  });

  testWidgets('toggling dark mode switch updates the provider', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(container.read(isDarkModeProvider), isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(container.read(isDarkModeProvider), isFalse);
  });
}
