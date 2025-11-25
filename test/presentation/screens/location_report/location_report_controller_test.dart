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
}
