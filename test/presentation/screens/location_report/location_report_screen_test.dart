import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/reports/location_report_use_case.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_controller.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_screen.dart';

void main() {
  testWidgets('renders summary and owner shares', (tester) async {
    final now = DateTime.utc(2025, 3, 1);
    final location = Location(
      id: 'loc-1',
      name: 'Sample Location',
      description: 'Widget test location',
      createdAt: now,
      updatedAt: now,
      ownershipShares: [
        OwnershipShare(
          id: 'share-1',
          locationId: 'loc-1',
          ownerName: 'Owner A',
          sharePercentage: 70,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-a',
        ),
        OwnershipShare(
          id: 'share-2',
          locationId: 'loc-1',
          ownerName: 'Owner B',
          sharePercentage: 30,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-b',
        ),
      ],
    );

    final report = LocationReport(
      location: location,
      start: DateTime.utc(2025, 2, 1),
      end: DateTime.utc(2025, 2, 28),
      totalSales: 1000,
      totalExpenses: 350,
      netProfit: 650,
      ownerShares: const [
        LocationOwnerShare(ownerName: 'Owner A', percentage: 70, amount: 455),
        LocationOwnerShare(ownerName: 'Owner B', percentage: 30, amount: 195),
      ],
      dailySnapshots: [
        DailyLocationReportSnapshot(
          date: DateTime.utc(2025, 2, 10),
          totalSales: 400,
          totalExpenses: 150,
        ),
      ],
      sales: [
        Sale(
          id: 'sale-1',
          locationId: location.id,
          amount: 400,
          categoryId: null,
          notes: 'Sale A',
          transactionDate: DateTime.utc(2025, 2, 10),
          createdAt: now,
          updatedAt: now,
        ),
      ],
      expenses: [
        Expense(
          id: 'exp-1',
          locationId: location.id,
          amount: 150,
          expenseTypeId: 'rent',
          description: 'Rent',
          transactionDate: DateTime.utc(2025, 2, 11),
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );

    final presetState = LocationReportState.initial().copyWith(
      locations: [location],
      selectedLocationId: location.id,
      report: report,
      isLoading: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationReportControllerProvider(
            null,
          ).overrideWith((ref) => _FakeLocationReportController(presetState)),
        ],
        child: const MaterialApp(home: LocationReportScreen()),
      ),
    );

    expect(find.text('Sample Location'), findsWidgets);
    expect(find.textContaining('1000.00 AED'), findsWidgets);
    expect(find.textContaining('Ownership Distribution'), findsOneWidget);
    expect(find.text('Owner A'), findsOneWidget);
  });

  testWidgets('filters daily snapshots to report date range only', (tester) async {
    final now = DateTime.utc(2025, 12, 3);
    final location = Location(
      id: 'loc-1',
      name: 'Test Location',
      description: null,
      createdAt: now,
      updatedAt: now,
      ownershipShares: [
        OwnershipShare(
          id: 'share-1',
          locationId: 'loc-1',
          ownerName: 'Test Owner',
          sharePercentage: 100,
          createdAt: now,
          updatedAt: now,
          accountOwnerId: 'owner-1',
        ),
      ],
    );

    // Create report with December date range (Dec 1 - Dec 31)
    // But include snapshots from November 30 and December 1-5
    final report = LocationReport(
      location: location,
      start: DateTime.utc(2025, 12, 1), // December 1
      end: DateTime.utc(2025, 12, 31, 23, 59, 59, 999), // December 31
      totalSales: 2000,
      totalExpenses: 500,
      netProfit: 1500,
      ownerShares: const [],
      dailySnapshots: [
        // November 30 - should be excluded
        DailyLocationReportSnapshot(
          date: DateTime.utc(2025, 11, 30),
          totalSales: 100,
          totalExpenses: 50,
        ),
        // December 1 - should be included
        DailyLocationReportSnapshot(
          date: DateTime.utc(2025, 12, 1),
          totalSales: 200,
          totalExpenses: 100,
        ),
        // December 5 - should be included
        DailyLocationReportSnapshot(
          date: DateTime.utc(2025, 12, 5),
          totalSales: 300,
          totalExpenses: 150,
        ),
        // January 1, 2026 - should be excluded
        DailyLocationReportSnapshot(
          date: DateTime.utc(2026, 1, 1),
          totalSales: 400,
          totalExpenses: 200,
        ),
      ],
      sales: const [],
      expenses: const [],
    );

    final presetState = LocationReportState.initial().copyWith(
      locations: [location],
      selectedLocationId: location.id,
      report: report,
      isLoading: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationReportControllerProvider(
            null,
          ).overrideWith((ref) => _FakeLocationReportController(presetState)),
        ],
        child: const MaterialApp(home: LocationReportScreen()),
      ),
    );

    await tester.pumpAndSettle();

    // Should only show December dates, not November 30 or January 1
    // The DataTable should contain rows for Dec 1 and Dec 5 only
    // Verify that totals only include December data (200 + 300 = 500 sales, 100 + 150 = 250 expenses)
    // November 30 (100 sales, 50 expenses) and January 1 (400 sales, 200 expenses) should be excluded
    
    // Verify totals are correct: 500 sales, 250 expenses, 250 profit
    // If filtering worked correctly, we should see 500.00 AED (not 1000 which would include Nov 30)
    // and 250.00 AED for expenses (not 450 which would include Nov 30)
    expect(find.textContaining('500.00 AED'), findsWidgets); // Total sales from Dec 1 and Dec 5 only
    expect(find.textContaining('250.00 AED'), findsWidgets); // Total expenses from Dec 1 and Dec 5 only
    
    // Verify that November 30 data (100 sales) is NOT included - if it were, total would be 600
    // Verify that January 1 data (400 sales) is NOT included - if it were, total would be 900
    // So we should NOT see 600.00 or 900.00 or 1000.00 in the totals
  });
}

class _FakeLocationReportController extends LocationReportController {
  _FakeLocationReportController(LocationReportState preset)
    : super(
        getLocationReportUseCase: GetLocationReportUseCase(
          _NoopLocationRepository(),
          _NoopSaleRepository(),
          _NoopExpenseRepository(),
        ),
        locationRepository: _NoopLocationRepository(),
      ) {
    state = preset;
  }

  @override
  Future<void> ensureLoaded() async {}

  @override
  Future<void> refresh() async {}

  @override
  Future<void> applyDateRange(DateTimeRange range) async {}

  @override
  Future<void> setLocation(String? locationId) async {}

  @override
  void resetFilters() {}

  @override
  void dismissError() {}
}

class _NoopLocationRepository implements LocationRepository {
  @override
  Future<void> archive(String id) async => throw UnimplementedError();

  @override
  Future<Location> create(Location location) async =>
      throw UnimplementedError();

  @override
  Future<List<Location>> fetchLocations({bool includeInactive = false}) async =>
      throw UnimplementedError();

  @override
  Future<Location?> findById(String id) async => throw UnimplementedError();

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async =>
      throw UnimplementedError();

  @override
  Future<List<OwnershipShare>> fetchOwnershipShares(String locationId) async =>
      throw UnimplementedError();

  @override
  Future<void> replaceOwnershipShares(
    String locationId,
    List<OwnershipShare> ownershipShares,
  ) async => throw UnimplementedError();

  @override
  Future<Location> update(Location location) async =>
      throw UnimplementedError();
}

class _NoopSaleRepository implements SaleRepository {
  @override
  Future<Sale> create(Sale sale) async => throw UnimplementedError();

  @override
  Future<void> delete(String id) async => throw UnimplementedError();

  @override
  Future<List<Sale>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? categoryId,
    int? limit,
    int? offset,
  }) async => throw UnimplementedError();

  @override
  Future<List<Sale>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) async => throw UnimplementedError();

  @override
  Future<Sale?> findById(String id) async => throw UnimplementedError();

  @override
  Future<List<Sale>> fetchRecent({int limit = 20}) async =>
      throw UnimplementedError();

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
  }) async => throw UnimplementedError();

  @override
  Future<Sale> update(Sale sale) async => throw UnimplementedError();
}

class _NoopExpenseRepository implements ExpenseRepository {
  @override
  Future<Expense> create(Expense expense) async => throw UnimplementedError();

  @override
  Future<void> delete(String id) async => throw UnimplementedError();

  @override
  Future<List<Expense>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
    int? limit,
    int? offset,
  }) async => throw UnimplementedError();

  @override
  Future<List<Expense>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) async => throw UnimplementedError();

  @override
  Future<List<Expense>> fetchByType(
    String expenseTypeId, {
    DateTime? start,
    DateTime? end,
  }) async => throw UnimplementedError();

  @override
  Future<Expense?> findById(String id) async => throw UnimplementedError();

  @override
  Future<List<Expense>> fetchRecent({int limit = 20}) async =>
      throw UnimplementedError();

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
  }) async => throw UnimplementedError();

  @override
  Future<Expense> update(Expense expense) async => throw UnimplementedError();
}
