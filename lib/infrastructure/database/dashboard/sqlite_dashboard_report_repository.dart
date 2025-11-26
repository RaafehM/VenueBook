import 'package:sqflite/sqflite.dart';
import 'package:venuebook/domain/entities/dashboard_metrics.dart';
import 'package:venuebook/domain/repositories/dashboard_report_repository.dart';

/// Aggregates dashboard metrics directly in SQLite using parameterized queries.
class SqliteDashboardReportRepository implements DashboardReportRepository {
  SqliteDashboardReportRepository(Database database) : _database = database;

  final Database _database;

  @override
  Future<List<SalesExpenseTrendPoint>> fetchSalesExpenseTrend({
    required DateTime start,
    required DateTime end,
  }) async {
    final normalizedStart = _startOfDay(start);
    final normalizedEnd = _startOfDay(end);
    final args = [
      _dateValue(normalizedStart),
      _dateValue(normalizedEnd),
      _dateValue(normalizedStart),
      _dateValue(normalizedEnd),
    ];

    final rows = await _database.rawQuery(_salesExpenseTrendQuery, args);
    final totalsByDay = <DateTime, _TrendTotals>{};
    for (final row in rows) {
      final dayString = row['day'] as String;
      final day = _parseDay(dayString);
      totalsByDay[day] = _TrendTotals(
        sales: (row['total_sales'] as num?)?.toDouble() ?? 0,
        expenses: (row['total_expenses'] as num?)?.toDouble() ?? 0,
      );
    }

    final result = <SalesExpenseTrendPoint>[];
    var cursor = normalizedStart;
    while (!cursor.isAfter(normalizedEnd)) {
      final totals = totalsByDay[cursor];
      result.add(
        SalesExpenseTrendPoint(
          date: cursor,
          totalSales: totals?.sales ?? 0,
          totalExpenses: totals?.expenses ?? 0,
        ),
      );
      cursor = cursor.add(const Duration(days: 1));
    }

    return List.unmodifiable(result);
  }

  @override
  Future<List<LocationProfitChartEntry>> fetchLocationProfits({
    required DateTime start,
    required DateTime end,
  }) async {
    final args = [
      _dateValue(start),
      _dateValue(end),
      _dateValue(start),
      _dateValue(end),
    ];
    final rows = await _database.rawQuery(_locationProfitQuery, args);
    if (rows.isEmpty) {
      return const [];
    }

    return List.unmodifiable(
      rows.map(
        (row) => LocationProfitChartEntry(
          locationId: row['location_id'] as String,
          locationName: row['location_name'] as String,
          totalSales: (row['total_sales'] as num?)?.toDouble() ?? 0,
          totalExpenses: (row['total_expenses'] as num?)?.toDouble() ?? 0,
        ),
      ),
    );
  }

  @override
  Future<List<CategoryBreakdownSlice>> fetchSalesCategoryBreakdown({
    required DateTime start,
    required DateTime end,
  }) async {
    final args = [_dateValue(start), _dateValue(end)];
    final rows = await _database.rawQuery(_salesCategoryBreakdownQuery, args);
    if (rows.isEmpty) {
      return const [];
    }

    final slices =
        rows
            .map(
              (row) => CategoryBreakdownSlice(
                id: row['category_id'] as String,
                label: row['category_name'] as String,
                amount: (row['total_amount'] as num?)?.toDouble() ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));

    return List.unmodifiable(slices);
  }

  DateTime _startOfDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  String _dateValue(DateTime value) => value.toUtc().toIso8601String();

  DateTime _parseDay(String day) => DateTime.parse('${day}T00:00:00.000Z');

  static const _salesExpenseTrendQuery = '''
SELECT day,
       SUM(sales_total) AS total_sales,
       SUM(expense_total) AS total_expenses
FROM (
  SELECT substr(transaction_date, 1, 10) AS day,
         SUM(amount) AS sales_total,
         0 AS expense_total
  FROM sales
  WHERE transaction_date BETWEEN ? AND ?
  GROUP BY day
  UNION ALL
  SELECT substr(transaction_date, 1, 10) AS day,
         0 AS sales_total,
         SUM(amount) AS expense_total
  FROM expenses
  WHERE transaction_date BETWEEN ? AND ?
  GROUP BY day
)
GROUP BY day
ORDER BY day ASC;
''';

  static const _locationProfitQuery = '''
WITH sales_totals AS (
  SELECT location_id, SUM(amount) AS total_sales
  FROM sales
  WHERE transaction_date BETWEEN ? AND ?
  GROUP BY location_id
),
expense_totals AS (
  SELECT location_id, SUM(amount) AS total_expenses
  FROM expenses
  WHERE transaction_date BETWEEN ? AND ?
  GROUP BY location_id
)
SELECT l.id AS location_id,
       l.name AS location_name,
       COALESCE(s.total_sales, 0) AS total_sales,
       COALESCE(e.total_expenses, 0) AS total_expenses
FROM locations l
LEFT JOIN sales_totals s ON s.location_id = l.id
LEFT JOIN expense_totals e ON e.location_id = l.id
WHERE s.total_sales IS NOT NULL OR e.total_expenses IS NOT NULL
ORDER BY (COALESCE(s.total_sales, 0) - COALESCE(e.total_expenses, 0)) DESC,
         l.name ASC;
''';

  static const _salesCategoryBreakdownQuery = '''
SELECT
  CASE
    WHEN s.category_id IS NULL OR s.category_id = ''
      THEN 'uncategorized'
    ELSE s.category_id
  END AS category_id,
  CASE
    WHEN s.category_id IS NULL OR s.category_id = ''
      THEN 'Uncategorized'
    ELSE COALESCE(c.name, 'Unknown category')
  END AS category_name,
  SUM(s.amount) AS total_amount
FROM sales s
LEFT JOIN sales_categories c ON c.id = s.category_id
WHERE s.transaction_date BETWEEN ? AND ?
GROUP BY category_id
ORDER BY total_amount DESC;
''';
}

class _TrendTotals {
  _TrendTotals({required this.sales, required this.expenses});

  final double sales;
  final double expenses;
}
