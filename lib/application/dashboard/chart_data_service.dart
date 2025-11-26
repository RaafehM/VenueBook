import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/services/app_logger.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/domain/entities/dashboard_metrics.dart';
import 'package:venuebook/domain/repositories/dashboard_report_repository.dart';

/// Aggregates dashboard chart data (charts requirement reference:
/// `docs/hub/development/phase-2-enhanced.md#3-enhanced-dashboard-with-charts`).
class ChartDataService {
  ChartDataService({
    required DashboardReportRepository dashboardReportRepository,
    required GetExpenseBreakdownUseCase getExpenseBreakdownUseCase,
    required GetTotalSalesForPeriodUseCase getTotalSalesForPeriodUseCase,
    required GetTotalExpensesForPeriodUseCase getTotalExpensesForPeriodUseCase,
  }) : _dashboardReportRepository = dashboardReportRepository,
       _getExpenseBreakdownUseCase = getExpenseBreakdownUseCase,
       _getTotalSalesForPeriodUseCase = getTotalSalesForPeriodUseCase,
       _getTotalExpensesForPeriodUseCase = getTotalExpensesForPeriodUseCase;

  final DashboardReportRepository _dashboardReportRepository;
  final GetExpenseBreakdownUseCase _getExpenseBreakdownUseCase;
  final GetTotalSalesForPeriodUseCase _getTotalSalesForPeriodUseCase;
  final GetTotalExpensesForPeriodUseCase _getTotalExpensesForPeriodUseCase;

  static const _cacheTtl = Duration(seconds: 5);
  final _cache = <_ChartCacheKey, _CachedChartEntry>{};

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
    final cacheKey = _ChartCacheKey(normalizedStart, normalizedEnd);
    final cached = _cache[cacheKey];
    if (cached != null && !cached.isExpired) {
      AppLogger.info('Chart cache hit for $cacheKey');
      return UseCaseResult.success(cached.data);
    }

    final breakdownResult = await _getExpenseBreakdownUseCase.execute(
      start: normalizedStart,
      end: normalizedEnd,
    );
    if (!breakdownResult.isSuccess) {
      final message =
          breakdownResult.error ?? 'Unable to load expense breakdown.';
      AppLogger.error('Chart expense breakdown failed: $message');
      return UseCaseResult.failure(message);
    }

    final expenseBreakdown = breakdownResult.data!;

    try {
      final trendFuture = _dashboardReportRepository.fetchSalesExpenseTrend(
        start: normalizedStart,
        end: normalizedEnd,
      );
      final locationFuture = _dashboardReportRepository.fetchLocationProfits(
        start: normalizedStart,
        end: normalizedEnd,
      );
      final salesBreakdownFuture = _dashboardReportRepository
          .fetchSalesCategoryBreakdown(
            start: normalizedStart,
            end: normalizedEnd,
          );

      final totalSalesResult = await _getTotalSalesForPeriodUseCase.execute(
        start: normalizedStart,
        end: normalizedEnd,
      );
      if (!totalSalesResult.isSuccess) {
        final message =
            totalSalesResult.error ?? 'Unable to calculate total sales.';
        AppLogger.error('Chart totals failed: $message');
        return UseCaseResult.failure(message);
      }

      final totalExpensesResult = await _getTotalExpensesForPeriodUseCase
          .execute(start: normalizedStart, end: normalizedEnd);
      if (!totalExpensesResult.isSuccess) {
        final message =
            totalExpensesResult.error ?? 'Unable to calculate total expenses.';
        AppLogger.error('Chart total expenses failed: $message');
        return UseCaseResult.failure(message);
      }

      final chartData = DashboardChartData(
        salesExpenseTrend: await trendFuture,
        locationProfits: await locationFuture,
        expenseBreakdown: _mapExpenseBreakdown(expenseBreakdown),
        salesBreakdown: await salesBreakdownFuture,
        totalSales: totalSalesResult.data ?? 0,
        totalExpenses: totalExpensesResult.data ?? 0,
      );

      _cache[cacheKey] = _CachedChartEntry(chartData);
      AppLogger.info('Chart cache updated for $cacheKey');
      return UseCaseResult.success(chartData);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Unable to load chart analytics',
        error: error,
        stackTrace: stackTrace,
      );
      return UseCaseResult.failure('Unable to load chart analytics: $error');
    }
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

  void clearCache() => _cache.clear();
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

class _ChartCacheKey {
  _ChartCacheKey(this.start, this.end);

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _ChartCacheKey && other.start == start && other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() =>
      '[${start.toIso8601String()} - ${end.toIso8601String()}]';
}

class _CachedChartEntry {
  _CachedChartEntry(this.data) : _timestamp = DateTime.now();

  final DashboardChartData data;
  final DateTime _timestamp;

  bool get isExpired =>
      DateTime.now().difference(_timestamp) > ChartDataService._cacheTtl;
}
