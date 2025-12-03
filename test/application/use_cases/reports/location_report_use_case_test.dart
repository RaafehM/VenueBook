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
        accountOwnerId: 'owner-alex',
      ),
      OwnershipShare(
        id: 'share-b',
        locationId: 'loc-1',
        ownerName: 'Blake',
        sharePercentage: 40,
        createdAt: now,
        updatedAt: now,
        accountOwnerId: 'owner-blake',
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

  group('All Locations aggregation', () {
    late Location uptown;

    setUp(() async {
      final now = DateTime.utc(2025, 1, 15);
      final uptownShares = [
        OwnershipShare(
          id: 'share-c',
          locationId: 'loc-2',
          ownerName: 'Alex',
          sharePercentage: 50,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-alex',
        ),
        OwnershipShare(
          id: 'share-d',
          locationId: 'loc-2',
          ownerName: 'Blake',
          sharePercentage: 50,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-blake',
        ),
      ];
      uptown = Location(
        id: 'loc-2',
        name: 'Uptown Cafe',
        description: 'Second branch',
        createdAt: now,
        updatedAt: now,
        ownershipShares: uptownShares,
      );
      await locationRepository.seed(uptown);

      // Add sales and expenses for uptown location
      await saleRepository.seed(
        Sale(
          id: 'sale-3',
          locationId: uptown.id,
          amount: 400,
          categoryId: null,
          notes: 'Uptown sale',
          transactionDate: DateTime.utc(2025, 1, 12),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await expenseRepository.seed(
        Expense(
          id: 'exp-2',
          locationId: uptown.id,
          amount: 100,
          expenseTypeId: 'utilities',
          description: 'Utilities',
          transactionDate: DateTime.utc(2025, 1, 12),
          createdAt: now,
          updatedAt: now,
        ),
      );
    });

    test('aggregates data from all locations when locationId is null', () async {
      final result = await useCase.execute(
        locationId: null,
        start: DateTime.utc(2025, 1, 1),
        end: DateTime.utc(2025, 1, 31),
      );

      expect(result.isSuccess, isTrue);
      final report = result.data!;
      
      // Verify totals are aggregated
      expect(report.totalSales, 1200); // 500 + 300 + 400
      expect(report.totalExpenses, 300); // 200 + 100
      expect(report.netProfit, 900); // 1200 - 300
      
      // Verify location is synthetic "All Locations"
      expect(report.location.id, '__ALL_LOCATIONS__');
      expect(report.location.name, 'All Locations');
      expect(report.location.description, 'Aggregate report for all locations');
      
      // Verify all sales and expenses are included
      expect(report.sales.length, 3);
      expect(report.expenses.length, 2);
    });

    test('aggregates owner shares across all locations', () async {
      final result = await useCase.execute(
        locationId: null,
        start: DateTime.utc(2025, 1, 1),
        end: DateTime.utc(2025, 1, 31),
      );

      expect(result.isSuccess, isTrue);
      final report = result.data!;
      
      // Downtown: 600 profit -> Alex 60% (360), Blake 40% (240)
      // Uptown: 300 profit -> Alex 50% (150), Blake 50% (150)
      // Total: Alex 510, Blake 390
      
      expect(report.ownerShares.length, 2);
      
      // Find Alex and Blake in the aggregated shares
      final alexShare = report.ownerShares.firstWhere(
        (share) => share.ownerName == 'Alex',
      );
      final blakeShare = report.ownerShares.firstWhere(
        (share) => share.ownerName == 'Blake',
      );
      
      // Alex: 360 + 150 = 510
      expect(alexShare.amount, closeTo(510, 0.01));
      
      // Blake: 240 + 150 = 390
      expect(blakeShare.amount, closeTo(390, 0.01));
      
      // Percentages should be based on total profit (900)
      // Alex: 510/900 = 56.67%
      expect(alexShare.percentage, closeTo(56.67, 0.1));
      // Blake: 390/900 = 43.33%
      expect(blakeShare.percentage, closeTo(43.33, 0.1));
    });

    test('includes daily snapshots from all locations', () async {
      final result = await useCase.execute(
        locationId: null,
        start: DateTime.utc(2025, 1, 1),
        end: DateTime.utc(2025, 1, 31),
      );

      expect(result.isSuccess, isTrue);
      final report = result.data!;
      
      // Should have snapshots for days with transactions
      expect(report.dailySnapshots.length, greaterThan(0));
      
      // Find snapshot for Jan 10 (downtown sales and expenses)
      final jan10Snapshot = report.dailySnapshots.firstWhere(
        (snapshot) => snapshot.date.year == 2025 &&
            snapshot.date.month == 1 &&
            snapshot.date.day == 10,
      );
      expect(jan10Snapshot.totalSales, 500);
      expect(jan10Snapshot.totalExpenses, 200);
      
      // Find snapshot for Jan 12 (uptown sales and expenses)
      final jan12Snapshot = report.dailySnapshots.firstWhere(
        (snapshot) => snapshot.date.year == 2025 &&
            snapshot.date.month == 1 &&
            snapshot.date.day == 12,
      );
      expect(jan12Snapshot.totalSales, 400);
      expect(jan12Snapshot.totalExpenses, 100);
    });

    test('handles locations with no profit correctly', () async {
      // Add a location with expenses greater than sales
      final now = DateTime.utc(2025, 1, 15);
      final lossLocation = Location(
        id: 'loc-3',
        name: 'Loss Location',
        description: 'Location with losses',
        createdAt: now,
        updatedAt: now,
        ownershipShares: [
          OwnershipShare(
            id: 'share-e',
            locationId: 'loc-3',
            ownerName: 'Charlie',
            sharePercentage: 100,
            createdAt: now,
            updatedAt: now,
            accountOwnerId: 'owner-charlie',
          ),
        ],
      );
      await locationRepository.seed(lossLocation);

      await saleRepository.seed(
        Sale(
          id: 'sale-4',
          locationId: lossLocation.id,
          amount: 50,
          categoryId: null,
          notes: 'Small sale',
          transactionDate: DateTime.utc(2025, 1, 13),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await expenseRepository.seed(
        Expense(
          id: 'exp-3',
          locationId: lossLocation.id,
          amount: 200,
          expenseTypeId: 'rent',
          description: 'High rent',
          transactionDate: DateTime.utc(2025, 1, 13),
          createdAt: now,
          updatedAt: now,
        ),
      );

      final result = await useCase.execute(
        locationId: null,
        start: DateTime.utc(2025, 1, 1),
        end: DateTime.utc(2025, 1, 31),
      );

      expect(result.isSuccess, isTrue);
      final report = result.data!;
      
      // Total should include the loss location
      expect(report.totalSales, 1250); // 1200 + 50
      expect(report.totalExpenses, 500); // 300 + 200
      expect(report.netProfit, 750); // 1250 - 500
      
      // Loss location should not contribute to owner shares (profit <= 0)
      // So only Alex and Blake should be in owner shares
      expect(report.ownerShares.length, 2);
      expect(
        report.ownerShares.any((share) => share.ownerName == 'Charlie'),
        isFalse,
      );
    });
  });
}
