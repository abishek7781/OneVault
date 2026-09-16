import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/features/documents/document_list_screen.dart';
import 'package:veyra/providers/database_providers.dart';

void main() {
  testWidgets('Document list shows empty state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          documentListProvider.overrideWith((ref) => Stream.value(const <Document>[])),
        ],
        child: const MaterialApp(home: DocumentListScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
