import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/features/dashboard/dashboard_screen.dart';
import 'package:veyra/providers/database_providers.dart';
import 'package:veyra/theme/app_theme.dart';
import 'package:veyra/theme/shimmer.dart';

Document _doc(String id, String title, {DateTime? expiryDate}) {
  final now = DateTime.now();
  return Document(
    id: id,
    title: title,
    category: DocumentCategory.other,
    reminderDaysBefore: 30,
    expiryDate: expiryDate,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  testWidgets('Dashboard shows a skeleton while documents are loading', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // A stream that never emits keeps the provider in AsyncLoading,
          // matching the real gap between unlocking and the first query
          // result from the database.
          documentListProvider.overrideWith(
            (ref) => Stream<List<Document>>.fromFuture(
              Completer<List<Document>>().future,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Shimmer), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('Dashboard shows empty state with no documents', (tester) async {
    // The dashboard's stat cards are square and size themselves off the
    // available width, so the default (unrealistically wide) test surface
    // makes them huge and pushes content below it. Use a phone-sized
    // viewport so layout matches what actually ships.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          documentListProvider.overrideWith(
            (ref) => Stream.value(const <Document>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('No documents yet'), findsOneWidget);
  });

  testWidgets('Dashboard splits documents into expired/expiring soon/total', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final documents = [
      _doc(
        '1',
        'Expired doc',
        expiryDate: now.subtract(const Duration(days: 5)),
      ),
      _doc('2', 'Expiring doc', expiryDate: now.add(const Duration(days: 5))),
      _doc('3', 'Fine doc', expiryDate: now.add(const Duration(days: 200))),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          documentListProvider.overrideWith((ref) => Stream.value(documents)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('1'),
      findsNWidgets(2),
    ); // Expired count and Expiring Soon count
    expect(find.text('3'), findsOneWidget); // Total Documents count
    // All three appear in the "Upcoming Expiry" preview (it includes any
    // document with a future or past expiry date, not just
    // expired/expiring-soon — see dashboard_screen.dart's `upcoming` list).
    expect(find.text('Expired doc'), findsOneWidget);
    expect(find.text('Expiring doc'), findsOneWidget);
    expect(find.text('Fine doc'), findsOneWidget);
  });
}
