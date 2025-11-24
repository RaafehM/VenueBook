import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/app/venue_book_app.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/sale_providers.dart';

import 'support/in_memory_location_repository.dart';
import 'support/in_memory_sale_repository.dart';

void main() {
  testWidgets('renders location management shell with empty state',
      (tester) async {
    final repository = InMemoryLocationRepository();
    final saleRepository = InMemorySaleRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationRepositoryProvider.overrideWithValue(repository),
          saleRepositoryProvider.overrideWithValue(saleRepository),
        ],
        child: const VenueBookApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Location Management'), findsOneWidget);
    expect(find.text('No locations yet'), findsOneWidget);
  });
}
