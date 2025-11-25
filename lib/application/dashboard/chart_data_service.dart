import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

/// Aggregates dashboard chart data (charts requirement reference:
/// `docs/hub/development/phase-2-enhanced.md#3-enhanced-dashboard-with-charts`).
class ChartDataService {
  ChartDataService({
    required GetSalesByDateRangeUseCase getSalesByDateRangeUseCase,
    required GetExpensesByDateRangeUseCase getExpensesByDateRangeUseCase,
    required GetExpenseBreakdownUseCase getExpenseBreakdownUseCase,
    required GetLocationsUseCase getLocationsUseCase,
    required GetSalesCategoriesUseCase getSalesCategoriesUseCase,
  }) : _getSalesByDateRangeUseCase = getSalesByDateRangeUseCase,
       _getExpensesByDateRangeUseCase = getExpensesByDateRangeUseCase,
       _getExpenseBreakdownUseCase = getExpenseBreakdownUseCase,
       _getLocationsUseCase = getLocationsUseCase,
       _getSalesCategoriesUseCase = getSalesCategoriesUseCase;

  final GetSalesByDateRangeUseCase _getSalesByDateRangeUseCase;
  final GetExpensesByDateRangeUseCase _getExpensesByDateRangeUseCase;
  final GetExpenseBreakdownUseCase _getExpenseBreakdownUseCase;
  final GetLocationsUseCase _getLocationsUseCase;
  final GetSalesCategoriesUseCase _getSalesCategoriesUseCase;

  static const _uncategorizedKey = '__uncategorized__';

  Future<UseCaseResult<DashboardChartData>> load({
    required DateTime start,
    required DateTime end,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure(
        'Start date must be before or equal to the end date.',
      );
    }

    final normalizedStart = start.toUtc();
    final normalizedEnd = end.toUtc();

    final salesResult = await _getSalesByDateRangeUseCase.execute(
      start: normalizedStart,
      end: normalizedEnd,
    );
    if (!salesResult.isSuccess) {
      return UseCaseResult.failure(
        salesResult.error ?? 'Unable to load sales for charts.',
      );
    }

    final expensesResult = await _getExpensesByDateRangeUseCase.execute(
      start: normalizedStart,
      end: normalizedEnd,
    );
    if (!expensesResult.isSuccess) {
      return UseCaseResult.failure(
        expensesResult.error ?? 'Unable to load expenses for charts.',
      );
    }

    final breakdownResult = await _getExpenseBreakdownUseCase.execute(
      start: normalizedStart,
      end: normalizedEnd,
    );
    if (!breakdownResult.isSuccess) {
      return UseCaseResult.failure(
        breakdownResult.error ?? 'Unable to load expense breakdown.',
      );
    }

    final locationsResult = await _getLocationsUseCase.execute(
      includeInactive: true,
    );
    if (!locationsResult.isSuccess) {
      return UseCaseResult.failure(
        locationsResult.error ?? 'Unable to load locations.',
      );
    }

    final categoryResult = await _getSalesCategoriesUseCase.execute(
      includeInactive: true,
    );
    if (!categoryResult.isSuccess) {
      return UseCaseResult.failure(
        categoryResult.error ?? 'Unable to load sales categories.',
      );
    }

    final sales = salesResult.data!;
    final expenses = expensesResult.data!;
    final expenseBreakdown = breakdownResult.data!;
    final locations = locationsResult.data!;
    final categories = categoryResult.data!;

    final chartData = DashboardChartData(
      salesExpenseTrend: _buildTrendPoints(
        sales,
        expenses,
        normalizedStart,
        normalizedEnd,
      ),
      locationProfits: _buildLocationProfits(sales, expenses, locations),
      expenseBreakdown: _mapExpenseBreakdown(expenseBreakdown),
      salesBreakdown: _buildSalesBreakdown(sales, categories),
      totalSales: _sumAmounts(sales, (sale) => sale.amount),
      totalExpenses: _sumAmounts(expenses, (expense) => expense.amount),
    );

    return UseCaseResult.success(chartData);
  }

  List<SalesExpenseTrendPoint> _buildTrendPoints(
    List<Sale> sales,
    List<Expense> expenses,
    DateTime start,
    DateTime end,
  ) {
    final buckets = <DateTime, _TrendAccumulator>{};

    var cursor = _startOfDay(start);
    final lastDay = _startOfDay(end);
    while (!cursor.isAfter(lastDay)) {
      buckets[cursor] = _TrendAccumulator();
      cursor = cursor.add(const Duration(days: 1));
    }

    for (final sale in sales) {
      final key = _startOfDay(sale.transactionDate);
      final accumulator = buckets.putIfAbsent(key, _TrendAccumulator.new);
      accumulator.sales += sale.amount;
    }

    for (final expense in expenses) {
      final key = _startOfDay(expense.transactionDate);
      final accumulator = buckets.putIfAbsent(key, _TrendAccumulator.new);
      accumulator.expenses += expense.amount;
    }

    final entries = buckets.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return List.unmodifiable(
      entries.map(
        (entry) => SalesExpenseTrendPoint(
          date: entry.key,
          totalSales: entry.value.sales,
          totalExpenses: entry.value.expenses,
        ),
      ),
    );
  }

  List<LocationProfitChartEntry> _buildLocationProfits(
    List<Sale> sales,
    List<Expense> expenses,
    List<Location> locations,
  ) {
    final buckets = <String, _LocationAccumulator>{};

    for (final sale in sales) {
      final accumulator = buckets.putIfAbsent(
        sale.locationId,
        _LocationAccumulator.new,
      );
      accumulator.sales += sale.amount;
    }

    for (final expense in expenses) {
      final accumulator = buckets.putIfAbsent(
        expense.locationId,
        _LocationAccumulator.new,
      );
      accumulator.expenses += expense.amount;
    }

    if (buckets.isEmpty) {
      return const [];
    }

    final locationNames = {
      for (final location in locations) location.id: location.name,
    };

    final entries =
        buckets.entries
            .map(
              (entry) => LocationProfitChartEntry(
                locationId: entry.key,
                locationName: locationNames[entry.key] ?? 'Unknown location',
                totalSales: entry.value.sales,
                totalExpenses: entry.value.expenses,
              ),
            )
            .toList()
          ..sort((a, b) => b.netProfit.compareTo(a.netProfit));

    return List.unmodifiable(entries);
  }

  List<CategoryBreakdownSlice> _mapExpenseBreakdown(
    List<ExpenseBreakdownEntry> entries,
  ) {
    if (entries.isEmpty) {
      return const [];
    }
    return List.unmodifiable(
      entries.map(
        (entry) => CategoryBreakdownSlice(
          id: entry.expenseTypeId,
          label: entry.expenseTypeName,
          amount: entry.amount,
        ),
      ),
    );
  }

  List<CategoryBreakdownSlice> _buildSalesBreakdown(
    List<Sale> sales,
    List<SalesCategory> categories,
  ) {
    if (sales.isEmpty) {
      return const [];
    }

    final totals = <String, double>{};
    for (final sale in sales) {
      final categoryKey = (sale.categoryId == null || sale.categoryId!.isEmpty)
          ? _uncategorizedKey
          : sale.categoryId!;
      totals.update(
        categoryKey,
        (value) => value + sale.amount,
        ifAbsent: () => sale.amount,
      );
    }

    final labels = {
      for (final category in categories) category.id: category.name,
    };

    final slices =
        totals.entries
            .map(
              (entry) => CategoryBreakdownSlice(
                id: entry.key == _uncategorizedKey
                    ? 'uncategorized'
                    : entry.key,
                label: entry.key == _uncategorizedKey
                    ? 'Uncategorized'
                    : labels[entry.key] ?? 'Unknown category',
                amount: entry.value,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));

    return List.unmodifiable(slices);
  }

  double _sumAmounts<T>(Iterable<T> items, double Function(T item) selector) {
    return items.fold<double>(0, (total, item) => total + selector(item));
  }

  DateTime _startOfDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
}

class DashboardChartData {
  const DashboardChartData({
    required this.salesExpenseTrend,
    required this.locationProfits,
    required this.expenseBreakdown,
    required this.salesBreakdown,
    required this.totalSales,
    required this.totalExpenses,
  });

  factory DashboardChartData.empty() => const DashboardChartData(
        salesExpenseTrend: [],
        locationProfits: [],
        expenseBreakdown: [],
        salesBreakdown: [],
        totalSales: 0,
        totalExpenses: 0,
      );

  final List<SalesExpenseTrendPoint> salesExpenseTrend;
  final List<LocationProfitChartEntry> locationProfits;
  final List<CategoryBreakdownSlice> expenseBreakdown;
  final List<CategoryBreakdownSlice> salesBreakdown;
  final double totalSales;
  final double totalExpenses;

  double get netProfit => totalSales - totalExpenses;
}

class SalesExpenseTrendPoint {
  const SalesExpenseTrendPoint({
    required this.date,
    required this.totalSales,
    required this.totalExpenses,
  });

  final DateTime date;
  final double totalSales;
  final double totalExpenses;

  double get profit => totalSales - totalExpenses;
}

class LocationProfitChartEntry {
  const LocationProfitChartEntry({
    required this.locationId,
    required this.locationName,
    required this.totalSales,
    required this.totalExpenses,
  });

  final String locationId;
  final String locationName;
  final double totalSales;
  final double totalExpenses;

  double get netProfit => totalSales - totalExpenses;
}

class CategoryBreakdownSlice {
  const CategoryBreakdownSlice({
    required this.id,
    required this.label,
    required this.amount,
  });

  final String id;
  final String label;
  final double amount;
}

class _TrendAccumulator {
  double sales = 0;
  double expenses = 0;
}

class _LocationAccumulator {
  double sales = 0;
  double expenses = 0;
}
