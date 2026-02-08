import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/attachment_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/sale_providers.dart';
import 'package:venuebook/application/providers/sales_category_providers.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';
import 'package:venuebook/presentation/screens/sales/sales_management_screen.dart';

import '../../../support/in_memory_attachment_repository.dart';
import '../../../support/in_memory_location_repository.dart';
import '../../../support/in_memory_sale_repository.dart';
import '../../../support/in_memory_sales_category_repository.dart';

void main() {
  group('SalesManagementScreen', () {
    testWidgets('shows empty state when no sales exist', (tester) async {
      final saleRepository = InMemorySaleRepository();
      final locationRepository = InMemoryLocationRepository();
      final salesCategoryRepository = InMemorySalesCategoryRepository();
      final attachmentRepository = InMemoryAttachmentRepository();
      final attachmentStorage = AttachmentFileStorage();
      await locationRepository.seed(_location('loc-1', 'Downtown'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            saleRepositoryProvider.overrideWithValue(saleRepository),
            locationRepositoryProvider.overrideWithValue(locationRepository),
            salesCategoryRepositoryProvider.overrideWithValue(
              salesCategoryRepository,
            ),
            attachmentRepositoryProvider.overrideWithValue(attachmentRepository),
            attachmentStorageProvider.overrideWithValue(attachmentStorage),
          ],
          child: const MaterialApp(home: SalesManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No sales recorded'), findsOneWidget);
      expect(find.text('Add Sale'), findsOneWidget);
      expect(find.textContaining('Date range'), findsOneWidget);
      expect(find.text('All locations'), findsOneWidget);
    });

    testWidgets('renders list of sales', (tester) async {
      final saleRepository = InMemorySaleRepository();
      final locationRepository = InMemoryLocationRepository();
      final salesCategoryRepository = InMemorySalesCategoryRepository();
      final attachmentRepository = InMemoryAttachmentRepository();
      final attachmentStorage = AttachmentFileStorage();
      await locationRepository.seed(_location('loc-1', 'Downtown'));
      // Use a date within the last 7 days (default range)
      final saleDate = DateTime.now().subtract(const Duration(days: 1));
      await saleRepository.seed(
        Sale(
          id: 'sale-1',
          locationId: 'loc-1',
          amount: 1200,
          transactionDate: saleDate,
          createdAt: saleDate,
          updatedAt: saleDate,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            saleRepositoryProvider.overrideWithValue(saleRepository),
            locationRepositoryProvider.overrideWithValue(locationRepository),
            salesCategoryRepositoryProvider.overrideWithValue(
              salesCategoryRepository,
            ),
            attachmentRepositoryProvider.overrideWithValue(attachmentRepository),
            attachmentStorageProvider.overrideWithValue(attachmentStorage),
          ],
          child: const MaterialApp(home: SalesManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Downtown'), findsOneWidget);
      expect(find.textContaining('1200'), findsOneWidget);
      expect(find.textContaining('Date range'), findsOneWidget);
    });
  });
}

Location _location(String id, String name) {
  final now = DateTime.utc(2025, 11, 24);
  return Location(
    id: id,
    name: name,
    description: '',
    createdAt: now,
    updatedAt: now,
    isActive: true,
    ownershipShares: [
      OwnershipShare(
        id: '${id}_share',
        locationId: id,
        ownerName: 'Owner',
        sharePercentage: 100,
        createdAt: now,
        updatedAt: now,
        accountOwnerId: 'owner-1',
      ),
    ],
  );
}
