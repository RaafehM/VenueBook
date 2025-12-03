import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/domain/entities/dashboard_metrics.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/domain/repositories/dashboard_report_repository.dart';

import '../../support/in_memory_expense_repository.dart';
import '../../support/in_memory_expense_type_repository.dart';
import '../../support/in_memory_location_repository.dart';
import '../../support/in_memory_sale_repository.dart';
import '../../support/in_memory_sales_category_repository.dart';

void main() {
  group('ChartDataService', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryLocationRepository locationRepository;
    late InMemoryExpenseTypeRepository expenseTypeRepository;
    late InMemorySalesCategoryRepository salesCategoryRepository;
    late ChartDataService service;

    setUp(() {
      saleRepository = InMemorySaleRepository();
      expenseRepository = InMemoryExpenseRepository();
      locationRepository = InMemoryLocationRepository();
      expenseTypeRepository = InMemoryExpenseTypeRepository();
      salesCategoryRepository = InMemorySalesCategoryRepository();

      service = ChartDataService(
        dashboardReportRepository: _FakeDashboardReportRepository(
          saleRepository: saleRepository,
          expenseRepository: expenseRepository,
          locationRepository: locationRepository,
          salesCategoryRepository: salesCategoryRepository,
        ),
        getExpenseBreakdownUseCase: GetExpenseBreakdownUseCase(
          expenseRepository,
          expenseTypeRepository,
        ),
        getTotalSalesForPeriodUseCase: GetTotalSalesForPeriodUseCase(
          saleRepository,
        ),
        getTotalExpensesForPeriodUseCase: GetTotalExpensesForPeriodUseCase(
          expenseRepository,
        ),
      );
    });

    test('fails when start date is after end date', () async {
      final start = DateTime.utc(2025, 1, 2);
      final end = DateTime.utc(2025, 1, 1);

      final result = await service.load(start: start, end: end);

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Start date must be before'));
    });

    test('aggregates trend, location, and breakdown data', () async {
      final base = DateTime.utc(2025, 1, 1);
      await locationRepository.seed(_location('loc-1', 'Downtown', base));
      await locationRepository.seed(_location('loc-2', 'Beach', base));

      await salesCategoryRepository.seed(
        SalesCategory(
          id: 'cat-food',
          name: 'Food',
          createdAt: base,
          updatedAt: base,
        ),
      );
      await salesCategoryRepository.seed(
        SalesCategory(
          id: 'cat-catering',
          name: 'Catering',
          createdAt: base,
          updatedAt: base,
        ),
      );

      await expenseTypeRepository.seed(
        ExpenseType(id: 'rent', name: 'Rent', createdAt: base, updatedAt: base),
      );
      await expenseTypeRepository.seed(
        ExpenseType(
          id: 'supplies',
          name: 'Supplies',
          createdAt: base,
          updatedAt: base,
        ),
      );

      await saleRepository.seed(
        _sale(
          id: 'sale-1',
          locationId: 'loc-1',
          categoryId: 'cat-food',
          amount: 1000,
          date: base,
        ),
      );
      await saleRepository.seed(
        _sale(
          id: 'sale-2',
          locationId: 'loc-1',
          categoryId: 'cat-catering',
          amount: 250,
          date: base.add(const Duration(days: 1)),
        ),
      );
      await saleRepository.seed(
        _sale(
          id: 'sale-3',
          locationId: 'loc-2',
          categoryId: null,
          amount: 200,
          date: base.add(const Duration(days: 2)),
        ),
      );

      await expenseRepository.seed(
        _expense(
          id: 'expense-1',
          locationId: 'loc-1',
          expenseTypeId: 'rent',
          amount: 300,
          date: base,
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-2',
          locationId: 'loc-2',
          expenseTypeId: 'supplies',
          amount: 100,
          date: base.add(const Duration(days: 1)),
        ),
      );

      final result = await service.load(
        start: base,
        end: base.add(const Duration(days: 2)),
      );

      expect(result.isSuccess, isTrue);
      final data = result.data!;

      expect(data.totalSales, closeTo(1450, 0.001));
      expect(data.totalExpenses, closeTo(400, 0.001));
      expect(data.salesExpenseTrend, hasLength(3));
      expect(data.salesExpenseTrend.first.totalSales, 1000);
      expect(data.salesExpenseTrend.last.totalExpenses, 0);

      expect(data.locationProfits, hasLength(2));
      expect(data.locationProfits.first.locationName, 'Downtown');
      expect(data.locationProfits.first.netProfit, closeTo(950, 0.001));

      expect(data.expenseBreakdown, hasLength(2));
      expect(data.expenseBreakdown.first.label, 'Rent');

      final salesSlices = data.salesBreakdown;
      expect(salesSlices, hasLength(3));
      expect(
        salesSlices.map((slice) => slice.label),
        containsAll(<String>['Food', 'Catering', 'Uncategorized']),
      );
    });

    test('returns cached data for repeated range requests', () async {
      final base = DateTime.utc(2025, 3, 1);
      await locationRepository.seed(_location('loc-1', 'Downtown', base));
      await salesCategoryRepository.seed(
        SalesCategory(
          id: 'cat-food',
          name: 'Food',
          createdAt: base,
          updatedAt: base,
        ),
      );
      await expenseTypeRepository.seed(
        ExpenseType(id: 'rent', name: 'Rent', createdAt: base, updatedAt: base),
      );

      await saleRepository.seed(
        _sale(
          id: 'sale-initial',
          locationId: 'loc-1',
          categoryId: 'cat-food',
          amount: 100,
          date: base,
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-initial',
          locationId: 'loc-1',
          expenseTypeId: 'rent',
          amount: 40,
          date: base,
        ),
      );

      final first = await service.load(start: base, end: base);
      expect(first.isSuccess, isTrue);

      await saleRepository.seed(
        _sale(
          id: 'sale-new',
          locationId: 'loc-1',
          categoryId: 'cat-food',
          amount: 500,
          date: base.add(const Duration(days: 1)),
        ),
      );

      final second = await service.load(start: base, end: base);

      expect(second.isSuccess, isTrue);
      expect(identical(first.data, second.data), isTrue);
    });
  });
}

Location _location(String id, String name, DateTime timestamp) {
  return Location(
    id: id,
    name: name,
    description: null,
    createdAt: timestamp,
    updatedAt: timestamp,
    ownershipShares: [
      OwnershipShare(
        id: '$id-owner',
        locationId: id,
        ownerName: 'Owner $id',
        sharePercentage: 100,
        createdAt: timestamp,
        updatedAt: timestamp,
        accountOwnerId: 'owner-$id',
      ),
    ],
  );
}

Sale _sale({
  required String id,
  required String locationId,
  required String? categoryId,
  required double amount,
  required DateTime date,
}) {
  return Sale(
    id: id,
    locationId: locationId,
    amount: amount,
    categoryId: categoryId,
    notes: 'Note $id',
    transactionDate: date,
    createdAt: date,
    updatedAt: date,
  );
}

Expense _expense({
  required String id,
  required String locationId,
  required String expenseTypeId,
  required double amount,
  required DateTime date,
}) {
  return Expense(
    id: id,
    locationId: locationId,
    expenseTypeId: expenseTypeId,
    amount: amount,
    description: 'Desc $id',
    transactionDate: date,
    createdAt: date,
    updatedAt: date,
  );
}

class _FakeDashboardReportRepository implements DashboardReportRepository {
  _FakeDashboardReportRepository({
    required this.saleRepository,
    required this.expenseRepository,
    required this.locationRepository,
    required this.salesCategoryRepository,
  });

  final InMemorySaleRepository saleRepository;
  final InMemoryExpenseRepository expenseRepository;
  final InMemoryLocationRepository locationRepository;
  final InMemorySalesCategoryRepository salesCategoryRepository;

  @override
  Future<List<SalesExpenseTrendPoint>> fetchSalesExpenseTrend({
    required DateTime start,
    required DateTime end,
  }) async {
    final normalizedStart = _startOfDay(start);
    final normalizedEnd = _startOfDay(end);
    final buckets = <DateTime, _TrendTotals>{};
    var cursor = normalizedStart;
    while (!cursor.isAfter(normalizedEnd)) {
      buckets[cursor] = _TrendTotals();
      cursor = cursor.add(const Duration(days: 1));
    }

    final sales = await saleRepository.fetchByDateRange(
      start: normalizedStart,
      end: normalizedEnd,
    );
    for (final sale in sales) {
      final key = _startOfDay(sale.transactionDate);
      final bucket = buckets[key] ??= _TrendTotals();
      bucket.sales += sale.amount;
    }

    final expenses = await expenseRepository.fetchByDateRange(
      start: normalizedStart,
      end: normalizedEnd,
    );
    for (final expense in expenses) {
      final key = _startOfDay(expense.transactionDate);
      final bucket = buckets[key] ??= _TrendTotals();
      bucket.expenses += expense.amount;
    }

    final entries = buckets.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries
        .map(
          (entry) => SalesExpenseTrendPoint(
            date: entry.key,
            totalSales: entry.value.sales,
            totalExpenses: entry.value.expenses,
          ),
        )
        .toList();
  }

  @override
  Future<List<LocationProfitChartEntry>> fetchLocationProfits({
    required DateTime start,
    required DateTime end,
  }) async {
    final sales = await saleRepository.fetchByDateRange(start: start, end: end);
    final expenses = await expenseRepository.fetchByDateRange(
      start: start,
      end: end,
    );

    final totals = <String, _LocationTotals>{};
    for (final sale in sales) {
      final bucket = totals.putIfAbsent(sale.locationId, _LocationTotals.new);
      bucket.sales += sale.amount;
    }
    for (final expense in expenses) {
      final bucket = totals.putIfAbsent(
        expense.locationId,
        _LocationTotals.new,
      );
      bucket.expenses += expense.amount;
    }

    if (totals.isEmpty) {
      return const [];
    }

    final locations = await locationRepository.fetchLocations(
      includeInactive: true,
    );
    final names = {for (final loc in locations) loc.id: loc.name};

    final entries =
        totals.entries
            .map(
              (entry) => LocationProfitChartEntry(
                locationId: entry.key,
                locationName: names[entry.key] ?? 'Unknown location',
                totalSales: entry.value.sales,
                totalExpenses: entry.value.expenses,
              ),
            )
            .toList()
          ..sort((a, b) => b.netProfit.compareTo(a.netProfit));
    return entries;
  }

  @override
  Future<List<CategoryBreakdownSlice>> fetchSalesCategoryBreakdown({
    required DateTime start,
    required DateTime end,
  }) async {
    final sales = await saleRepository.fetchByDateRange(start: start, end: end);
    if (sales.isEmpty) {
      return const [];
    }

    final totals = <String, double>{};
    for (final sale in sales) {
      final key = (sale.categoryId == null || sale.categoryId!.isEmpty)
          ? 'uncategorized'
          : sale.categoryId!;
      totals.update(
        key,
        (value) => value + sale.amount,
        ifAbsent: () => sale.amount,
      );
    }

    final categories = await salesCategoryRepository.getAll(
      includeInactive: true,
    );
    final names = {
      for (final category in categories) category.id: category.name,
    };

    final slices =
        totals.entries
            .map(
              (entry) => CategoryBreakdownSlice(
                id: entry.key,
                label: entry.key == 'uncategorized'
                    ? 'Uncategorized'
                    : names[entry.key] ?? 'Unknown category',
                amount: entry.value,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));
    return slices;
  }

  DateTime _startOfDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
}

class _TrendTotals {
  double sales = 0;
  double expenses = 0;
}

class _LocationTotals {
  double sales = 0;
  double expenses = 0;
}
