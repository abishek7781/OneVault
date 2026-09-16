import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';

import 'package:veyra/features/lock/lock_screen.dart';
import 'package:veyra/providers/lock_providers.dart';
import 'package:veyra/providers/settings_providers.dart';
import 'package:veyra/services/app_lock_service.dart';

import 'support/fake_local_auth.dart';
import 'support/fake_secure_storage.dart';

void main() {
  setUp(() {
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
    LocalAuthPlatform.instance = FakeLocalAuth();
  });

  testWidgets('first launch sets up a name, PIN, and unlocks', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LockScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Veyra'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Your name'), 'Abishek');
    await tester.enterText(find.widgetWithText(TextField, 'PIN'), '1234');
    await tester.enterText(find.widgetWithText(TextField, 'Confirm PIN'), '1234');
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(container.read(isUnlockedProvider), isTrue);
    expect(container.read(userNameProvider), 'Abishek');
  });

  testWidgets('empty name on setup shows an error and does not unlock', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LockScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'PIN'), '1234');
    await tester.enterText(find.widgetWithText(TextField, 'Confirm PIN'), '1234');
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Please tell us your name'), findsOneWidget);
    expect(container.read(isUnlockedProvider), isFalse);
  });

  testWidgets('mismatched PINs on setup show an error and do not unlock', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LockScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Your name'), 'Abishek');
    await tester.enterText(find.widgetWithText(TextField, 'PIN'), '1234');
    await tester.enterText(find.widgetWithText(TextField, 'Confirm PIN'), '9999');
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('PINs do not match'), findsOneWidget);
    expect(container.read(isUnlockedProvider), isFalse);
  });

  testWidgets('wrong PIN then correct PIN unlocks', (tester) async {
    await AppLockService.instance.setPin('4321');

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LockScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enter your PIN'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'PIN'), '0000');
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Incorrect PIN'), findsOneWidget);
    expect(container.read(isUnlockedProvider), isFalse);

    await tester.enterText(find.widgetWithText(TextField, 'PIN'), '4321');
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(container.read(isUnlockedProvider), isTrue);
  });
}
