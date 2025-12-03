import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/reports/location_report_use_case.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_controller.dart';

import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_location_repository.dart';
import '../../../support/in_memory_sale_repository.dart';

void main() {
  late InMemorySaleRepository saleRepository;
  late InMemoryExpenseRepository expenseRepository;
  late InMemoryLocationRepository locationRepository;
  late LocationReportController controller;
  late Location location;
  late DateTime rangeStart;
  late DateTime rangeEnd;

  setUp(() async {
    saleRepository = InMemorySaleRepository();
    expenseRepository = InMemoryExpenseRepository();
    locationRepository = InMemoryLocationRepository();
    final useCase = GetLocationReportUseCase(
      locationRepository,
      saleRepository,
      expenseRepository,
    );
    controller = LocationReportController(
      getLocationReportUseCase: useCase,
      locationRepository: locationRepository,
    );

    final now = DateTime.utc(2025, 2, 1);
    rangeStart = DateTime.utc(2025, 1, 1);
    rangeEnd = DateTime.utc(2025, 1, 31, 23, 59, 59);
    location = Location(
      id: 'loc-1',
      name: 'Test Location',
      description: 'For controller tests',
      createdAt: now,
      updatedAt: now,
      ownershipShares: [
        OwnershipShare(
          id: 'share-1',
          locationId: 'loc-1',
          ownerName: 'Owner',
          sharePercentage: 100,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-1',
        ),
      ],
    );
    await locationRepository.seed(location);

    await saleRepository.seed(
      Sale(
        id: 'sale-1',
        locationId: location.id,
        amount: 250,
        categoryId: null,
        notes: 'Initial sale',
        transactionDate: DateTime.utc(2025, 1, 15),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await expenseRepository.seed(
      Expense(
        id: 'exp-1',
        locationId: location.id,
        amount: 50,
        expenseTypeId: 'rent',
        description: 'Rent',
        transactionDate: DateTime.utc(2025, 1, 16),
        createdAt: now,
        updatedAt: now,
      ),
    );
  });

  test('ensureLoaded hydrates locations and report', () async {
    controller.state = controller.state.copyWith(
      filterStart: rangeStart,
      filterEnd: rangeEnd,
    );
    await controller.ensureLoaded();
    final state = controller.state;
    expect(state.locations.length, 1);
    expect(state.selectedLocationId, location.id);
    expect(state.report, isNotNull);
    expect(state.report!.totalSales, 250);
  });

  test('refresh reflects updated transactions', () async {
    controller.state = controller.state.copyWith(
      filterStart: rangeStart,
      filterEnd: rangeEnd,
    );
    await controller.ensureLoaded();
    await saleRepository.create(
      Sale(
        id: 'sale-2',
        locationId: location.id,
        amount: 100,
        categoryId: null,
        notes: 'Second sale',
        transactionDate: DateTime.utc(2025, 1, 20),
        createdAt: DateTime.utc(2025, 1, 20),
        updatedAt: DateTime.utc(2025, 1, 20),
      ),
    );

    await controller.refresh();
    expect(controller.state.report!.totalSales, 350);
  });

  group('All Locations aggregation', () {
    late Location secondLocation;

    setUp(() async {
      final now = DateTime.utc(2025, 2, 1);
      secondLocation = Location(
        id: 'loc-2',
        name: 'Second Location',
        description: 'Another location',
        createdAt: now,
        updatedAt: now,
        ownershipShares: [
          OwnershipShare(
            id: 'share-2',
            locationId: 'loc-2',
            ownerName: 'Owner 2',
            sharePercentage: 100,
            createdAt: now,
            updatedAt: now,
            accountOwnerId: 'owner-2',
          ),
        ],
      );
      await locationRepository.seed(secondLocation);

      await saleRepository.seed(
        Sale(
          id: 'sale-2',
          locationId: secondLocation.id,
          amount: 150,
          categoryId: null,
          notes: 'Second location sale',
          transactionDate: DateTime.utc(2025, 1, 17),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await expenseRepository.seed(
        Expense(
          id: 'exp-2',
          locationId: secondLocation.id,
          amount: 30,
          expenseTypeId: 'utilities',
          description: 'Utilities',
          transactionDate: DateTime.utc(2025, 1, 18),
          createdAt: now,
          updatedAt: now,
        ),
      );
    });

    test('refresh with All Locations selected loads aggregate report', () async {
      // Set up state with null locationId (All Locations) and date range
      controller.state = LocationReportState(
        isLoading: false,
        locations: [location, secondLocation],
        selectedLocationId: null, // All Locations
        filterStart: rangeStart,
        filterEnd: rangeEnd,
      );
      
      await controller.refresh();

      final state = controller.state;
      expect(state.report, isNotNull);
      
      // Should have synthetic "All Locations" location
      expect(state.report!.location.id, '__ALL_LOCATIONS__');
      expect(state.report!.location.name, 'All Locations');
      
      // Should aggregate both locations
      expect(state.report!.totalSales, 400); // 250 + 150
      expect(state.report!.totalExpenses, 80); // 50 + 30
      expect(state.report!.netProfit, 320); // 400 - 80
      
      // Should include all sales and expenses
      expect(state.report!.sales.length, 2);
      expect(state.report!.expenses.length, 2);
    });

    test('refresh with null locationId loads aggregate report', () async {
      // Set up state with null locationId and date range
      controller.state = LocationReportState(
        isLoading: false,
        locations: [location, secondLocation],
        selectedLocationId: null, // All Locations
        filterStart: rangeStart,
        filterEnd: rangeEnd,
      );
      
      await controller.refresh();

      final state = controller.state;
      expect(state.report, isNotNull);
      expect(state.report!.location.id, '__ALL_LOCATIONS__');
      expect(state.report!.totalSales, 400);
    });

    test('applyDateRange works with All Locations selected', () async {
      // Set up state with null locationId (All Locations) and date range
      controller.state = LocationReportState(
        isLoading: false,
        locations: [location, secondLocation],
        selectedLocationId: null, // All Locations
        filterStart: rangeStart,
        filterEnd: rangeEnd,
      );
      await controller.refresh();

      // Verify initial report is loaded
      expect(controller.state.report, isNotNull);
      expect(controller.state.report!.location.id, '__ALL_LOCATIONS__');

      // Change date range
      final newRange = DateTimeRange(
        start: DateTime.utc(2025, 1, 25),
        end: DateTime.utc(2025, 1, 31),
      );
      await controller.applyDateRange(newRange);

      // Verify report is still generated after date range change
      final state = controller.state;
      expect(state.report, isNotNull);
      expect(state.report!.location.id, '__ALL_LOCATIONS__');
      // Verify filter dates were updated
      expect(state.filterStart, isNotNull);
      expect(state.filterEnd, isNotNull);
    });
  });
}
