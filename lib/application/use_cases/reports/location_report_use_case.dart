import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';

/// Aggregated report describing how a single location is performing for the
/// selected period.
class LocationReport {
  const LocationReport({
    required this.location,
    required this.start,
    required this.end,
    required this.totalSales,
    required this.totalExpenses,
    required this.netProfit,
    required this.ownerShares,
    required this.dailySnapshots,
    required this.sales,
    required this.expenses,
  });

  final Location location;
  final DateTime start;
  final DateTime end;
  final double totalSales;
  final double totalExpenses;
  final double netProfit;
  final List<LocationOwnerShare> ownerShares;
  final List<DailyLocationReportSnapshot> dailySnapshots;
  final List<Sale> sales;
  final List<Expense> expenses;

  bool get hasTransactions => sales.isNotEmpty || expenses.isNotEmpty;
}

/// Owner share allocation derived from the location's ownership structure.
class LocationOwnerShare {
  const LocationOwnerShare({
    required this.ownerName,
    required this.percentage,
    required this.amount,
  });

  final String ownerName;
  final double percentage;
  final double amount;
}

/// Daily snapshot used to plot charts or show tabular summaries.
class DailyLocationReportSnapshot {
  const DailyLocationReportSnapshot({
    required this.date,
    required this.totalSales,
    required this.totalExpenses,
  });

  final DateTime date;
  final double totalSales;
  final double totalExpenses;

  double get profit => totalSales - totalExpenses;
}

class GetLocationReportUseCase {
  GetLocationReportUseCase(
    this._locationRepository,
    this._saleRepository,
    this._expenseRepository,
  );

  final LocationRepository _locationRepository;
  final SaleRepository _saleRepository;
  final ExpenseRepository _expenseRepository;

  Future<UseCaseResult<LocationReport>> execute({
    required String locationId,
    required DateTime start,
    required DateTime end,
  }) async {
    final trimmedLocationId = _normalize(locationId);
    if (trimmedLocationId == null) {
      return UseCaseResult.failure('A location is required for this report.');
    }
    if (start.isAfter(end)) {
      return UseCaseResult.failure(
        'Start date must be before or equal to the end date.',
      );
    }

    final normalizedStart = start.toUtc();
    final normalizedEnd = end.toUtc();

    try {
      final location = await _locationRepository.findById(trimmedLocationId);
      if (location == null) {
        return UseCaseResult.failure(
          'Location "$trimmedLocationId" was not found.',
        );
      }

      final salesFuture = _saleRepository.fetchByDateRange(
        start: normalizedStart,
        end: normalizedEnd,
        locationId: trimmedLocationId,
      );
      final expensesFuture = _expenseRepository.fetchByDateRange(
        start: normalizedStart,
        end: normalizedEnd,
        locationId: trimmedLocationId,
      );

      final sales = await salesFuture;
      final expenses = await expensesFuture;
      final sortedSales = List<Sale>.from(sales)
        ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
      final sortedExpenses = List<Expense>.from(expenses)
        ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

      final totalSales = _sumAmounts(sortedSales, (sale) => sale.amount);
      final totalExpenses = _sumAmounts(
        sortedExpenses,
        (expense) => expense.amount,
      );
      final netProfit = totalSales - totalExpenses;
      final ownerShares = _buildOwnerShares(
        location.ownershipShares,
        netProfit,
      );
      final dailySnapshots = _buildDailySnapshots(
        normalizedStart,
        normalizedEnd,
        sortedSales,
        sortedExpenses,
      );

      final report = LocationReport(
        location: location,
        start: normalizedStart,
        end: normalizedEnd,
        totalSales: totalSales,
        totalExpenses: totalExpenses,
        netProfit: netProfit,
        ownerShares: ownerShares,
        dailySnapshots: dailySnapshots,
        sales: List.unmodifiable(sortedSales),
        expenses: List.unmodifiable(sortedExpenses),
      );

      return UseCaseResult.success(report);
    } catch (error) {
      return UseCaseResult.failure(
        'Unable to build location report. ${error.toString()}',
      );
    }
  }

  List<LocationOwnerShare> _buildOwnerShares(
    List<OwnershipShare> shares,
    double netProfit,
  ) {
    if (shares.isEmpty) {
      return const [];
    }
    final activeShares = shares.where((share) => share.isActive).toList()
      ..sort((a, b) => b.sharePercentage.compareTo(a.sharePercentage));
    return activeShares
        .map(
          (share) => LocationOwnerShare(
            ownerName: share.ownerName,
            percentage: share.sharePercentage,
            amount: netProfit * (share.sharePercentage / 100),
          ),
        )
        .toList(growable: false);
  }

  List<DailyLocationReportSnapshot> _buildDailySnapshots(
    DateTime start,
    DateTime end,
    List<Sale> sales,
    List<Expense> expenses,
  ) {
    final buckets = <DateTime, _DailyBucket>{};

    var cursor = _startOfDay(start);
    final lastDay = _startOfDay(end);
    while (!cursor.isAfter(lastDay)) {
      buckets[cursor] = _DailyBucket();
      cursor = cursor.add(const Duration(days: 1));
    }

    for (final sale in sales) {
      final key = _startOfDay(sale.transactionDate);
      final bucket = buckets.putIfAbsent(key, _DailyBucket.new);
      bucket.sales += sale.amount;
    }
    for (final expense in expenses) {
      final key = _startOfDay(expense.transactionDate);
      final bucket = buckets.putIfAbsent(key, _DailyBucket.new);
      bucket.expenses += expense.amount;
    }

    final entries = buckets.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return entries
        .map(
          (entry) => DailyLocationReportSnapshot(
            date: entry.key,
            totalSales: entry.value.sales,
            totalExpenses: entry.value.expenses,
          ),
        )
        .toList(growable: false);
  }

  double _sumAmounts<T>(Iterable<T> items, double Function(T item) selector) {
    return items.fold<double>(0, (total, item) => total + selector(item));
  }

  DateTime _startOfDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  String? _normalize(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}

class _DailyBucket {
  double sales = 0;
  double expenses = 0;
}
