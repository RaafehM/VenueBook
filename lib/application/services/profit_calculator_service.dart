import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/owner_withdrawal_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';

/// Service responsible for calculating profits and owner share distributions.
///
/// Requirements reference:
/// - `docs/hub/development/phase-1-mvp.md#7-simple-profit-calculations`
/// - `docs/hub/overview/tech_specs.md#43-calculated-fields`
class ProfitCalculatorService {
  ProfitCalculatorService({
    required SaleRepository saleRepository,
    required ExpenseRepository expenseRepository,
    required OwnerWithdrawalRepository ownerWithdrawalRepository,
    required LocationRepository locationRepository,
    AccountOwnerRepository? accountOwnerRepository,
  }) : _saleRepository = saleRepository,
       _expenseRepository = expenseRepository,
       _ownerWithdrawalRepository = ownerWithdrawalRepository,
       _locationRepository = locationRepository;

  static const double _epsilon = 0.0001;

  final SaleRepository _saleRepository;
  final ExpenseRepository _expenseRepository;
  final OwnerWithdrawalRepository _ownerWithdrawalRepository;
  final LocationRepository _locationRepository;

  /// Calculates the profit summary for the supplied [start] → [end] period.
  ///
  /// Follows the calculation order documented in the MVP plan:
  /// 1. Period profit = sales − expenses
  /// 2. Profit after withdrawals = period profit − withdrawals
  /// 3. Owner share profit is derived from profit after withdrawals
  Future<UseCaseResult<ProfitCalculationResult>> calculate({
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
      final totalSalesFuture = _saleRepository.sumByDateRange(
        start: start,
        end: end,
      );
      final totalExpensesFuture = _expenseRepository.sumByDateRange(
        start: start,
        end: end,
      );
      final withdrawalsFuture = _ownerWithdrawalRepository.fetchByDateRange(
        start: normalizedStart,
        end: normalizedEnd,
      );
      final locationsFuture = _locationRepository.fetchLocations(
        includeInactive: true,
      );
      
      final salesDailyFuture = _saleRepository.getDailySalesTotals(
        start: start,
        end: end,
      );
      final expensesDailyFuture = _expenseRepository.getDailyExpenseTotals(
        start: start,
        end: end,
      );
      
      final salesLocationFuture = _saleRepository.getLocationSalesTotals(
        start: start,
        end: end,
      );
      final expensesLocationFuture = _expenseRepository.getLocationExpenseTotals(
        start: start,
        end: end,
      );

      final totalSales = await totalSalesFuture;
      final totalExpenses = await totalExpensesFuture;
      final withdrawals = await withdrawalsFuture;
      final locations = await locationsFuture;
      final salesDaily = await salesDailyFuture;
      final expensesDaily = await expensesDailyFuture;
      final salesLocation = await salesLocationFuture;
      final expensesLocation = await expensesLocationFuture;

      final periodProfit = totalSales - totalExpenses;
      final totalWithdrawals = _sumAmounts<OwnerWithdrawal>(
        withdrawals,
        (withdrawal) => withdrawal.amount,
      );
      final profitAfterWithdrawals = periodProfit - totalWithdrawals;

      final locationMap = {
        for (final location in locations) location.id: location,
      };
      
      // We don't have referencedLocationIds directly from Sales object list anymore.
      // But we have locationIds from the aggregated results.
      final referencedLocationIds = {
        ...salesLocation.map((s) => s.locationId),
        ...expensesLocation.map((e) => e.locationId),
      };

      for (final id in referencedLocationIds) {
        if (!locationMap.containsKey(id)) {
          final fallback = await _locationRepository.findById(id);
          if (fallback != null) {
            locationMap[id] = fallback;
          }
           // UseCaseResult.failure if not found? Old logic did:
           // if (fallback == null) return failure.
           // But here maybe we just ignore?
           // Let's stick to old logic strictness.
           if (fallback == null) {
             return UseCaseResult.failure(
               'Location "\$id" referenced by transactions was not found.',
             );
           }
        }
      }

      final locationAccumulators = _buildLocationAccumulatorsFromTotals(
        locationMap,
        salesLocation,
        expensesLocation,
      );
      final locationBreakdowns = _buildLocationBreakdowns(
        locationAccumulators,
        periodProfit,
        profitAfterWithdrawals,
      );
      final ownerProfits = _aggregateOwnerProfitsWithWithdrawals(
        locationBreakdowns,
        normalizedStart,
        normalizedEnd,
        withdrawals,
      );
      final dailyProfits = _buildDailyProfitsFromTotals(
        start,
        end,
        salesDaily,
        expensesDaily,
      );
      final undistributedProfit = _calculateUndistributedProfit(
        locationBreakdowns,
        profitAfterWithdrawals,
      );

      final result = ProfitCalculationResult(
        start: normalizedStart,
        end: normalizedEnd,
        totalSales: totalSales,
        totalExpenses: totalExpenses,
        periodProfit: periodProfit,
        totalWithdrawals: totalWithdrawals,
        profitAfterWithdrawals: profitAfterWithdrawals,
        dailyProfits: dailyProfits,
        locationBreakdowns: locationBreakdowns,
        ownerProfits: ownerProfits,
        undistributedProfit: undistributedProfit,
      );

      return UseCaseResult.success(result);
    } catch (error) {
      return UseCaseResult.failure(
        'Unable to calculate profit summary. ${error.toString()}',
      );
    }
  }

  double _calculateUndistributedProfit(
    List<LocationProfitBreakdown> breakdowns,
    double profitAfterWithdrawals,
  ) {
    final distributed = breakdowns.fold<double>(
      0,
      (total, breakdown) => total + breakdown.adjustedProfit,
    );
    return profitAfterWithdrawals - distributed;
  }

  List<LocationProfitBreakdown> _buildLocationBreakdowns(
    List<_LocationAccumulator> accumulators,
    double periodProfit,
    double profitAfterWithdrawals,
  ) {
    final hasDistributableBase = periodProfit.abs() > _epsilon;

    return accumulators
        .map((accumulator) {
          final adjustedProfit = hasDistributableBase
              ? profitAfterWithdrawals * (accumulator.netProfit / periodProfit)
              : 0.0;

          final allocations = accumulator.location.ownershipShares
              .where((share) => share.isActive)
              .map(
                (share) => OwnerShareAllocation(
                  ownerName: share.ownerName,
                  accountOwnerId: share.accountOwnerId,
                  percentage: share.sharePercentage,
                  amount: adjustedProfit * (share.sharePercentage / 100),
                ),
              )
              .toList(growable: false);

          return LocationProfitBreakdown(
            locationId: accumulator.location.id,
            locationName: accumulator.location.name,
            totalSales: accumulator.totalSales,
            totalExpenses: accumulator.totalExpenses,
            netProfit: accumulator.netProfit,
            adjustedProfit: adjustedProfit,
            ownerAllocations: allocations,
          );
        })
        .toList(growable: false);
  }

  List<_LocationAccumulator> _buildLocationAccumulatorsFromTotals(
    Map<String, Location> locations,
    List<LocationTotal> salesTotals,
    List<LocationTotal> expenseTotals,
  ) {
    final map = {
      for (final entry in locations.entries)
        entry.key: _LocationAccumulator(location: entry.value),
    };

    for (final sale in salesTotals) {
      final accumulator = map[sale.locationId];
      if (accumulator != null) {
        accumulator.totalSales += sale.amount;
      }
    }

    for (final expense in expenseTotals) {
      final accumulator = map[expense.locationId];
      if (accumulator != null) {
        accumulator.totalExpenses += expense.amount;
      }
    }

    return map.values.toList(growable: false)
      ..sort((a, b) => a.location.createdAt.compareTo(b.location.createdAt));
  }

  List<DailyProfitSnapshot> _buildDailyProfitsFromTotals(
    DateTime start,
    DateTime end,
    List<DailyTotal> salesTotals,
    List<DailyTotal> expenseTotals,
  ) {
    final map = <DateTime, _DailyAccumulator>{};

    DateTime cursor = _startOfLocalDay(start);
    final last = _startOfLocalDay(end);
    while (!cursor.isAfter(last)) {
      map[cursor] = _DailyAccumulator();
      cursor = cursor.add(const Duration(days: 1));
    }

    // Now simply set the values from the pre-aggregated and locally-grouped totals
    for (final total in salesTotals) {
      // The `date` in DailyTotal is already the local date (midnight)
      // We ensure we map it to our timeline.
      // If the date from SQL is outside our cursor range (shouldn't be due to filter), we ignore or add?
      // Since map is initialized with 0s for all days in range, we just update if exists.
      final key = _startOfLocalDay(total.date);
      final accumulator = map[key];
      if (accumulator != null) {
        accumulator.sales += total.amount;
      }
    }

    for (final total in expenseTotals) {
      final key = _startOfLocalDay(total.date);
      final accumulator = map[key];
      if (accumulator != null) {
        accumulator.expenses += total.amount;
      }
    }

    final entries = map.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return entries
        .map(
          (entry) => DailyProfitSnapshot(
            date: entry.key,
            totalSales: entry.value.sales,
            totalExpenses: entry.value.expenses,
          ),
        )
        .toList(growable: false);
  }

  List<OwnerProfitShare> _aggregateOwnerProfitsWithWithdrawals(
    List<LocationProfitBreakdown> breakdowns,
    DateTime start,
    DateTime end,
    List<OwnerWithdrawal> allWithdrawals,
  ) {
    // Group by accountOwnerId when available, fallback to ownerName
    final map = <String, _OwnerProfitAccumulator>{};

    for (final breakdown in breakdowns) {
      for (final allocation in breakdown.ownerAllocations) {
        final key = allocation.accountOwnerId ?? allocation.ownerName;
        map.update(
          key,
          (current) {
            current.amount += allocation.amount;
            // Keep the accountOwnerId if available
            if (allocation.accountOwnerId != null) {
              current.accountOwnerId = allocation.accountOwnerId;
            }
            return current;
          },
          ifAbsent: () => _OwnerProfitAccumulator(
            ownerName: allocation.ownerName,
            accountOwnerId: allocation.accountOwnerId,
            amount: allocation.amount,
          ),
        );
      }
    }

    // Filter withdrawals for each owner from the pre-fetched list
    final ownerWithdrawals = <String, double>{};
    for (final entry in map.entries) {
      double total = 0.0;
      if (entry.value.accountOwnerId != null) {
        // Filter by accountOwnerId
        total = allWithdrawals
            .where((w) => w.accountOwnerId == entry.value.accountOwnerId)
            .fold<double>(0, (sum, w) => sum + w.amount);
      } else {
        // Fallback or skip if not linked
        total = 0.0;
      }
      ownerWithdrawals[entry.key] = total;
    }

    final entries = map.values
        .map(
          (accumulator) {
            final key = accumulator.accountOwnerId ?? accumulator.ownerName;
            final withdrawals = ownerWithdrawals[key] ?? 0.0;
            return OwnerProfitShare(
              ownerName: accumulator.ownerName,
              accountOwnerId: accumulator.accountOwnerId,
              amount: accumulator.amount,
              withdrawals: withdrawals,
              profitAfterWithdrawals: accumulator.amount - withdrawals,
            );
          },
        )
        .toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));

    return List.unmodifiable(entries);
  }

  double _sumAmounts<T>(Iterable<T> items, double Function(T item) selector) {
    return items.fold<double>(0, (total, item) => total + selector(item));
  }

  DateTime _startOfLocalDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}

/// Aggregate output from [ProfitCalculatorService.calculate].
class ProfitCalculationResult {
  const ProfitCalculationResult({
    required this.start,
    required this.end,
    required this.totalSales,
    required this.totalExpenses,
    required this.periodProfit,
    required this.totalWithdrawals,
    required this.profitAfterWithdrawals,
    required this.dailyProfits,
    required this.locationBreakdowns,
    required this.ownerProfits,
    required this.undistributedProfit,
  });

  factory ProfitCalculationResult.empty() {
    final now = DateTime.now().toUtc();
    return ProfitCalculationResult(
      start: now,
      end: now,
      totalSales: 0,
      totalExpenses: 0,
      periodProfit: 0,
      totalWithdrawals: 0,
      profitAfterWithdrawals: 0,
      dailyProfits: const [],
      locationBreakdowns: const [],
      ownerProfits: const [],
      undistributedProfit: 0,
    );
  }

  final DateTime start;
  final DateTime end;
  final double totalSales;
  final double totalExpenses;
  final double periodProfit;
  final double totalWithdrawals;
  final double profitAfterWithdrawals;
  final List<DailyProfitSnapshot> dailyProfits;
  final List<LocationProfitBreakdown> locationBreakdowns;
  final List<OwnerProfitShare> ownerProfits;
  final double undistributedProfit;
}

/// Daily profit snapshot used for trends and charts.
class DailyProfitSnapshot {
  const DailyProfitSnapshot({
    required this.date,
    required this.totalSales,
    required this.totalExpenses,
  });

  final DateTime date;
  final double totalSales;
  final double totalExpenses;

  double get profit => totalSales - totalExpenses;
}

/// Per-location aggregation of sales, expenses and owner share distribution.
class LocationProfitBreakdown {
  const LocationProfitBreakdown({
    required this.locationId,
    required this.locationName,
    required this.totalSales,
    required this.totalExpenses,
    required this.netProfit,
    required this.adjustedProfit,
    required this.ownerAllocations,
  });

  final String locationId;
  final String locationName;
  final double totalSales;
  final double totalExpenses;
  final double netProfit;
  final double adjustedProfit;
  final List<OwnerShareAllocation> ownerAllocations;
}

/// Owner distribution entry for a specific location.
class OwnerShareAllocation {
  const OwnerShareAllocation({
    required this.ownerName,
    required this.percentage,
    required this.amount,
    this.accountOwnerId,
  });

  final String ownerName;
  final String? accountOwnerId;
  final double percentage;
  final double amount;
}

/// Aggregated owner profit across all locations.
class OwnerProfitShare {
  const OwnerProfitShare({
    required this.ownerName,
    required this.amount,
    this.accountOwnerId,
    this.withdrawals = 0.0,
    this.profitAfterWithdrawals,
  });

  final String ownerName;
  final String? accountOwnerId;
  final double amount;
  final double withdrawals;
  final double? profitAfterWithdrawals;

  /// Profit after withdrawals (owner profit - owner withdrawals).
  double get profitAfterWithdrawalsValue =>
      profitAfterWithdrawals ?? (amount - withdrawals);
}

class _LocationAccumulator {
  _LocationAccumulator({required this.location});

  final Location location;
  double totalSales = 0;
  double totalExpenses = 0;

  double get netProfit => totalSales - totalExpenses;
}

class _DailyAccumulator {
  double sales = 0;
  double expenses = 0;
}

class _OwnerProfitAccumulator {
  _OwnerProfitAccumulator({
    required this.ownerName,
    this.accountOwnerId,
    required this.amount,
  });

  final String ownerName;
  String? accountOwnerId;
  double amount;
}
