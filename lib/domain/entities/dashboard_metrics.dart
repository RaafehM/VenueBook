/// Shared data structures for dashboard analytics and charting.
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

  static const uncategorizedId = 'uncategorized';

  final String id;
  final String label;
  final double amount;
}
