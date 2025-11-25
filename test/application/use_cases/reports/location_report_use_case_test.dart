import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/reports/location_report_use_case.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_location_repository.dart';
import '../../../support/in_memory_sale_repository.dart';

void main() {
  late InMemorySaleRepository saleRepository;
  late InMemoryExpenseRepository expenseRepository;
  late InMemoryLocationRepository locationRepository;
  late GetLocationReportUseCase useCase;
  late Location downtown;

  setUp(() async {
    saleRepository = InMemorySaleRepository();
    expenseRepository = InMemoryExpenseRepository();
    locationRepository = InMemoryLocationRepository();
    useCase = GetLocationReportUseCase(
      locationRepository,
      saleRepository,
      expenseRepository,
    );

    final now = DateTime.utc(2025, 1, 15);
    final shares = [
      OwnershipShare(
        id: 'share-a',
        locationId: 'loc-1',
        ownerName: 'Alex',
        sharePercentage: 60,
        createdAt: now,
        updatedAt: now,
      ),
      OwnershipShare(
        id: 'share-b',
        locationId: 'loc-1',
        ownerName: 'Blake',
        sharePercentage: 40,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    downtown = Location(
      id: 'loc-1',
      name: 'Downtown Cafe',
      description: 'Main branch',
      createdAt: now,
      updatedAt: now,
      ownershipShares: shares,
    );
    await locationRepository.seed(downtown);

    await saleRepository.seed(
      Sale(
        id: 'sale-1',
        locationId: downtown.id,
        amount: 500,
        categoryId: null,
        notes: 'Morning rush',
        transactionDate: DateTime.utc(2025, 1, 10),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await saleRepository.seed(
      Sale(
        id: 'sale-2',
        locationId: downtown.id,
        amount: 300,
        categoryId: null,
        notes: 'Evening shift',
        transactionDate: DateTime.utc(2025, 1, 11),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await expenseRepository.seed(
      Expense(
        id: 'exp-1',
        locationId: downtown.id,
        amount: 200,
        expenseTypeId: 'rent',
        description: 'Rent',
        transactionDate: DateTime.utc(2025, 1, 10),
        createdAt: now,
        updatedAt: now,
      ),
    );
  });

  test('returns aggregated totals and owner share breakdown', () async {
    final result = await useCase.execute(
      locationId: downtown.id,
      start: DateTime.utc(2025, 1, 1),
      end: DateTime.utc(2025, 1, 31),
    );

    expect(result.isSuccess, isTrue);
    final report = result.data!;
    expect(report.totalSales, 800);
    expect(report.totalExpenses, 200);
    expect(report.netProfit, 600);
    expect(report.ownerShares.length, 2);
    expect(report.ownerShares.first.ownerName, 'Alex');
    expect(report.ownerShares.first.amount, closeTo(360, 0.0001));
    expect(report.ownerShares.last.amount, closeTo(240, 0.0001));
    expect(report.dailySnapshots.length, greaterThan(0));
    expect(report.sales.length, 2);
    expect(report.expenses.length, 1);
  });

  test('fails when location is missing', () async {
    final result = await useCase.execute(
      locationId: 'missing',
      start: DateTime.utc(2025, 1, 1),
      end: DateTime.utc(2025, 1, 31),
    );

    expect(result.isSuccess, isFalse);
    expect(result.error, contains('not found'));
  });

  test('fails when start date is after end date', () async {
    final result = await useCase.execute(
      locationId: downtown.id,
      start: DateTime.utc(2025, 2, 1),
      end: DateTime.utc(2025, 1, 1),
    );

    expect(result.isSuccess, isFalse);
    expect(result.error, contains('Start date must be before or equal'));
  });
}
