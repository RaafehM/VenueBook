import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';
import 'package:venuebook/presentation/screens/sales/sales_controller.dart';
import 'package:venuebook/presentation/shared/sort_direction.dart';

import '../../../support/in_memory_attachment_repository.dart';
import '../../../support/in_memory_location_repository.dart';
import '../../../support/in_memory_sale_repository.dart';
import '../../../support/in_memory_sales_category_repository.dart';

void main() {
  Sale buildSale({required String id, required DateTime transactionDate}) {
    final now = DateTime.now().toUtc();
    return Sale(
      id: id,
      locationId: 'loc-1',
      amount: 100,
      transactionDate: transactionDate,
      createdAt: now,
      updatedAt: now,
    );
  }

  Location buildLocation() {
    final now = DateTime.now().toUtc();
    return Location(
      id: 'loc-1',
      name: 'Main Hall',
      description: null,
      createdAt: now,
      updatedAt: now,
      isActive: true,
      ownershipShares: [
        OwnershipShare(
          id: 'share-1',
          locationId: 'loc-1',
          ownerName: 'Owner 1',
          sharePercentage: 100,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-1',
        ),
      ],
    );
  }

  SalesController buildController({
    required SaleRepository saleRepository,
    required LocationRepository locationRepository,
  }) {
    final validation = SaleValidationService();
    final salesCategoryRepository = InMemorySalesCategoryRepository();
    final attachmentStorage = AttachmentFileStorage();
    final attachmentValidator = AttachmentValidationService();
    return SalesController(
      createSaleUseCase: CreateSaleUseCase(saleRepository, validation),
      updateSaleUseCase: UpdateSaleUseCase(saleRepository, validation),
      deleteSaleUseCase: DeleteSaleUseCase(saleRepository),
      getSalesByDateRangeUseCase: GetSalesByDateRangeUseCase(saleRepository),
      locationRepository: locationRepository,
      getSalesCategoriesUseCase: GetSalesCategoriesUseCase(
        salesCategoryRepository,
      ),
      dataRefreshNotifier: DataRefreshNotifier(),
      createAttachmentUseCase: CreateAttachmentUseCase(
        InMemoryAttachmentRepository(),
        attachmentStorage,
        attachmentValidator,
      ),
      deleteAttachmentsForReferenceUseCase:
          DeleteAttachmentsForReferenceUseCase(
            InMemoryAttachmentRepository(),
            attachmentStorage,
          ),
    );
  }

  group('SalesController sorting', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryLocationRepository locationRepository;
    late SalesController controller;

    setUp(() {
      saleRepository = InMemorySaleRepository();
      locationRepository = InMemoryLocationRepository();
      controller = buildController(
        saleRepository: saleRepository,
        locationRepository: locationRepository,
      );
      controller.state = controller.state.copyWith(
        sales: [
          buildSale(id: 'newer', transactionDate: DateTime.utc(2025, 11, 24)),
          buildSale(id: 'older', transactionDate: DateTime.utc(2025, 11, 22)),
        ],
      );
    });

    test('toggles to ascending order when requested', () {
      controller.setSortDirection(SortDirection.ascending);

      expect(controller.state.sales.first.id, 'older');
      expect(controller.state.sortDirection, SortDirection.ascending);
    });

    test('returns to descending order', () {
      controller.setSortDirection(SortDirection.ascending);
      controller.setSortDirection(SortDirection.descending);

      expect(controller.state.sales.first.id, 'newer');
      expect(controller.state.sortDirection, SortDirection.descending);
    });
  });

  group('SalesController pagination', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryLocationRepository locationRepository;
    late SalesController controller;

    setUp(() async {
      saleRepository = InMemorySaleRepository();
      locationRepository = InMemoryLocationRepository();
      await locationRepository.seed(buildLocation());
      controller = buildController(
        saleRepository: saleRepository,
        locationRepository: locationRepository,
      );
      final now = DateTime.now().toUtc();
      for (var i = 0; i < 60; i++) {
        await saleRepository.seed(
          buildSale(
            id: 'sale-$i',
            transactionDate: now.subtract(Duration(minutes: i)),
          ),
        );
      }
      await controller.refresh();
    });

    test('loadMore appends additional sales when available', () async {
      expect(controller.state.sales.length, 50);
      expect(controller.state.hasMore, isTrue);

      await controller.loadMore();

      expect(controller.state.sales.length, 60);
      expect(controller.state.hasMore, isFalse);
    });
  });
}
