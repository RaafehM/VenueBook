import 'package:venuebook/domain/entities/dashboard_metrics.dart';

/// Provides aggregated dashboard analytics sourced from the persistence layer.
abstract class DashboardReportRepository {
  Future<List<SalesExpenseTrendPoint>> fetchSalesExpenseTrend({
    required DateTime start,
    required DateTime end,
  });

  Future<List<LocationProfitChartEntry>> fetchLocationProfits({
    required DateTime start,
    required DateTime end,
  });

  Future<List<CategoryBreakdownSlice>> fetchSalesCategoryBreakdown({
    required DateTime start,
    required DateTime end,
  });
}
