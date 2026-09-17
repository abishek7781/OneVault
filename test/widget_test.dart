import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/features/documents/document_list_screen.dart';
import 'package:veyra/providers/database_providers.dart';
import 'package:veyra/theme/app_theme.dart';

void main() {
  testWidgets('Document list shows empty state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          documentListProvider.overrideWith(
            (ref) => Stream.value(const <Document>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DocumentListScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
