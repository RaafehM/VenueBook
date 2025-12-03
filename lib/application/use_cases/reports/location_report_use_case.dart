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
    String? locationId,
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

    try {
      // Handle "All Locations" aggregation
      if (locationId == null) {
        return await _buildAllLocationsReport(
          normalizedStart,
          normalizedEnd,
        );
      }

      // Handle single location report
      final trimmedLocationId = _normalize(locationId);
      if (trimmedLocationId == null) {
        return UseCaseResult.failure('A location is required for this report.');
      }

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

  Future<UseCaseResult<LocationReport>> _buildAllLocationsReport(
    DateTime start,
    DateTime end,
  ) async {
    try {
      // Fetch all sales and expenses across all locations
      final salesFuture = _saleRepository.fetchByDateRange(
        start: start,
        end: end,
        locationId: null,
      );
      final expensesFuture = _expenseRepository.fetchByDateRange(
        start: start,
        end: end,
        locationId: null,
      );
      final locationsFuture = _locationRepository.fetchLocations(
        includeInactive: true,
      );

      final sales = await salesFuture;
      final expenses = await expensesFuture;
      final locations = await locationsFuture;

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

      // Build aggregated owner shares across all locations
      final ownerShares = _buildAggregatedOwnerShares(
        locations,
        sortedSales,
        sortedExpenses,
        start,
        end,
      );

      final dailySnapshots = _buildDailySnapshots(
        start,
        end,
        sortedSales,
        sortedExpenses,
      );

      // Create synthetic "All Locations" location
      final allLocationsLocation = Location(
        id: '__ALL_LOCATIONS__',
        name: 'All Locations',
        description: 'Aggregate report for all locations',
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
        isActive: true,
        ownershipShares: ownerShares
            .map(
              (share) {
                // Find accountOwnerId from the original locations
                // We need to look up the accountOwnerId for this ownerName
                String? accountOwnerId;
                for (final location in locations) {
                  final matchingShare = location.ownershipShares.firstWhere(
                    (s) => s.ownerName == share.ownerName && s.isActive,
                    orElse: () => location.ownershipShares.first,
                  );
                  if (matchingShare.ownerName == share.ownerName) {
                    accountOwnerId = matchingShare.accountOwnerId;
                    break;
                  }
                }
                if (accountOwnerId == null) {
                  throw StateError(
                    'Could not find accountOwnerId for owner ${share.ownerName}',
                  );
                }
                return OwnershipShare(
                  id: '${share.ownerName}_all',
                  locationId: '__ALL_LOCATIONS__',
                  ownerName: share.ownerName,
                  sharePercentage: share.percentage,
                  createdAt: DateTime.now().toUtc(),
                  updatedAt: DateTime.now().toUtc(),
                  isActive: true,
                  accountOwnerId: accountOwnerId,
                );
              },
            )
            .toList(),
      );

      final report = LocationReport(
        location: allLocationsLocation,
        start: start,
        end: end,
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
        'Unable to build all locations report. ${error.toString()}',
      );
    }
  }

  List<LocationOwnerShare> _buildAggregatedOwnerShares(
    List<Location> locations,
    List<Sale> allSales,
    List<Expense> allExpenses,
    DateTime start,
    DateTime end,
  ) {
    // Calculate profit per location
    final locationProfits = <String, double>{};
    final locationSales = <String, List<Sale>>{};
    final locationExpenses = <String, List<Expense>>{};

    for (final location in locations) {
      final locationSalesList = allSales
          .where((sale) => sale.locationId == location.id)
          .toList();
      final locationExpensesList = allExpenses
          .where((expense) => expense.locationId == location.id)
          .toList();

      locationSales[location.id] = locationSalesList;
      locationExpenses[location.id] = locationExpensesList;

      final locationTotalSales =
          _sumAmounts(locationSalesList, (sale) => sale.amount);
      final locationTotalExpenses =
          _sumAmounts(locationExpensesList, (expense) => expense.amount);
      locationProfits[location.id] = locationTotalSales - locationTotalExpenses;
    }

    // Aggregate owner shares across all locations
    // For each owner, sum their profit share from all locations
    final ownerTotalProfit = <String, double>{};
    final ownerTotalPercentage = <String, double>{};
    final ownerAccountIds = <String, String>{}; // Map ownerName to accountOwnerId
    final ownerNames = <String, String>{}; // Map accountOwnerId to ownerName

    for (final location in locations) {
      final locationProfit = locationProfits[location.id] ?? 0.0;
      if (locationProfit <= 0) {
        continue; // Skip locations with no profit
      }

      for (final share in location.ownershipShares) {
        if (!share.isActive) {
          continue;
        }

        final ownerKey = share.accountOwnerId;
        final ownerShareAmount = locationProfit * (share.sharePercentage / 100);

        ownerTotalProfit[ownerKey] =
            (ownerTotalProfit[ownerKey] ?? 0.0) + ownerShareAmount;
        // Track weighted average percentage (simplified - just sum for now)
        ownerTotalPercentage[ownerKey] =
            (ownerTotalPercentage[ownerKey] ?? 0.0) +
                share.sharePercentage;
        ownerAccountIds[share.ownerName] = share.accountOwnerId;
        ownerNames[share.accountOwnerId] = share.ownerName;
      }
    }

    // Calculate total profit for percentage calculation
    final totalProfit = ownerTotalProfit.values.fold<double>(0, (a, b) => a + b);

    // Build LocationOwnerShare list
    final aggregatedShares = <LocationOwnerShare>[];
    for (final entry in ownerTotalProfit.entries) {
      final accountOwnerId = entry.key;
      final profitAmount = entry.value;
      final ownerName = ownerNames[accountOwnerId] ?? accountOwnerId;
      // Calculate percentage based on total aggregated profit
      final percentage = totalProfit > 0
          ? (profitAmount / totalProfit) * 100
          : 0.0;

      aggregatedShares.add(
        LocationOwnerShare(
          ownerName: ownerName,
          percentage: percentage,
          amount: profitAmount,
        ),
      );
    }

    // Sort by amount descending
    aggregatedShares.sort((a, b) => b.amount.compareTo(a.amount));

    return aggregatedShares;
  }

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
