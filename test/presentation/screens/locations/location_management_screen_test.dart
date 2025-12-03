import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/presentation/screens/locations/location_management_screen.dart';

import '../../../support/in_memory_location_repository.dart';

void main() {
  group('LocationManagementScreen', () {
    testWidgets('shows empty state when no locations exist', (tester) async {
      final repository = InMemoryLocationRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [locationRepositoryProvider.overrideWithValue(repository)],
          child: const MaterialApp(home: LocationManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No locations yet'), findsOneWidget);
      expect(find.text('Add Location'), findsWidgets);
    });

    testWidgets('renders locations and details panel', (tester) async {
      final repository = InMemoryLocationRepository();
      await repository.seed(
        _sampleLocation(id: 'loc-1', name: 'Downtown Café'),
      );
      await repository.seed(
        _sampleLocation(
          id: 'loc-2',
          name: 'Mall Kiosk',
          description: 'Second branch',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [locationRepositoryProvider.overrideWithValue(repository)],
          child: const MaterialApp(home: LocationManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Downtown Café'), findsWidgets);
      expect(find.text('Mall Kiosk'), findsWidgets);
      expect(find.text('Ownership Shares'), findsOneWidget);

      await tester.tap(find.text('Mall Kiosk'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Second branch'), findsWidgets);
    });
  });
}

Location _sampleLocation({
  required String id,
  required String name,
  String? description,
}) {
  final now = DateTime.utc(2025, 11, 24);
  return Location(
    id: id,
    name: name,
    description: description,
    createdAt: now,
    updatedAt: now,
    ownershipShares: [
      OwnershipShare(
        id: '${id}_share1',
        locationId: id,
        ownerName: 'Owner A',
        sharePercentage: 60,
        createdAt: now,
        updatedAt: now,
        accountOwnerId: 'owner-a',
      ),
      OwnershipShare(
        id: '${id}_share2',
        locationId: id,
        ownerName: 'Owner B',
        sharePercentage: 40,
        createdAt: now,
        updatedAt: now,
        accountOwnerId: 'owner-b',
      ),
    ],
  );
}
