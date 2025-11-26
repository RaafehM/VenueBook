import 'package:venuebook/domain/entities/dashboard_metrics.dart';
import 'package:venuebook/domain/repositories/dashboard_report_repository.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';
import 'package:venuebook/domain/repositories/sales_category_repository.dart';

class FakeDashboardReportRepository implements DashboardReportRepository {
  FakeDashboardReportRepository({
    required SaleRepository saleRepository,
    required ExpenseRepository expenseRepository,
    required LocationRepository locationRepository,
    required SalesCategoryRepository salesCategoryRepository,
  })  : _saleRepository = saleRepository,
        _expenseRepository = expenseRepository,
        _locationRepository = locationRepository,
        _salesCategoryRepository = salesCategoryRepository;

  final SaleRepository _saleRepository;
  final ExpenseRepository _expenseRepository;
  final LocationRepository _locationRepository;
  final SalesCategoryRepository _salesCategoryRepository;

  @override
  Future<List<SalesExpenseTrendPoint>> fetchSalesExpenseTrend({
    required DateTime start,
    required DateTime end,
  }) async {
    final sales = await _saleRepository.fetchByDateRange(
      start: start,
      end: end,
    );
    final expenses = await _expenseRepository.fetchByDateRange(
      start: start,
      end: end,
    );
    final buckets = <DateTime, _TrendTotals>{};
    var cursor = DateTime.utc(start.year, start.month, start.day);
    final last = DateTime.utc(end.year, end.month, end.day);
    while (!cursor.isAfter(last)) {
      buckets[cursor] = _TrendTotals();
      cursor = cursor.add(const Duration(days: 1));
    }
    for (final sale in sales) {
      final key = DateTime.utc(
        sale.transactionDate.year,
        sale.transactionDate.month,
        sale.transactionDate.day,
      );
      final totals = buckets.putIfAbsent(key, _TrendTotals.new);
      totals.sales += sale.amount;
    }
    for (final expense in expenses) {
      final key = DateTime.utc(
        expense.transactionDate.year,
        expense.transactionDate.month,
        expense.transactionDate.day,
      );
      final totals = buckets.putIfAbsent(key, _TrendTotals.new);
      totals.expenses += expense.amount;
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
        .toList(growable: false);
  }

  @override
  Future<List<LocationProfitChartEntry>> fetchLocationProfits({
    required DateTime start,
    required DateTime end,
  }) async {
    final sales = await _saleRepository.fetchByDateRange(
      start: start,
      end: end,
    );
    final expenses = await _expenseRepository.fetchByDateRange(
      start: start,
      end: end,
    );
    final totals = <String, _LocationTotals>{};
    for (final sale in sales) {
      final bucket = totals.putIfAbsent(sale.locationId, _LocationTotals.new);
      bucket.sales += sale.amount;
    }
    for (final expense in expenses) {
      final bucket =
          totals.putIfAbsent(expense.locationId, _LocationTotals.new);
      bucket.expenses += expense.amount;
    }
    final locations =
        await _locationRepository.fetchLocations(includeInactive: true);
    final names = {for (final location in locations) location.id: location.name};
    final entries = totals.entries
        .map(
          (entry) => LocationProfitChartEntry(
            locationId: entry.key,
            locationName: names[entry.key] ?? entry.key,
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
    final sales = await _saleRepository.fetchByDateRange(
      start: start,
      end: end,
    );
    if (sales.isEmpty) {
      return const [];
    }
    final categories =
        await _salesCategoryRepository.getAll(includeInactive: true);
    final names = {for (final category in categories) category.id: category.name};
    final totals = <String, double>{};
    for (final sale in sales) {
      final key =
          (sale.categoryId == null || sale.categoryId!.isEmpty)
              ? CategoryBreakdownSlice.uncategorizedId
              : sale.categoryId!;
      totals.update(
        key,
        (value) => value + sale.amount,
        ifAbsent: () => sale.amount,
      );
    }
    final slices = totals.entries
        .map(
          (entry) => CategoryBreakdownSlice(
            id: entry.key,
            label: entry.key == CategoryBreakdownSlice.uncategorizedId
                ? 'Uncategorized'
                : names[entry.key] ?? 'Unknown',
            amount: entry.value,
          ),
        )
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return slices;
  }
}

class _TrendTotals {
  double sales = 0;
  double expenses = 0;
}

class _LocationTotals {
  double sales = 0;
  double expenses = 0;
}

