import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

/// Rich report describing how expenses are distributed across types and
/// locations for a requested period.
class ExpenseBreakdownReport {
  const ExpenseBreakdownReport({
    required this.totalAmount,
    required this.groups,
  });

  final double totalAmount;
  final List<ExpenseBreakdownGroup> groups;

  bool get hasData => groups.isNotEmpty && totalAmount > 0;
}

class ExpenseBreakdownGroup {
  const ExpenseBreakdownGroup({
    required this.expenseTypeId,
    required this.expenseTypeName,
    required this.amount,
    required this.percentageOfTotal,
    required this.locationShares,
  });

  final String expenseTypeId;
  final String expenseTypeName;
  final double amount;
  final double percentageOfTotal;
  final List<LocationBreakdownShare> locationShares;
}

class LocationBreakdownShare {
  const LocationBreakdownShare({
    required this.locationId,
    required this.locationName,
    required this.amount,
    required this.percentageOfGroup,
  });

  final String locationId;
  final String locationName;
  final double amount;
  final double percentageOfGroup;
}

class GetExpenseBreakdownReportUseCase {
  GetExpenseBreakdownReportUseCase(
    this._expenseRepository,
    this._expenseTypeRepository,
    this._locationRepository,
  );

  final ExpenseRepository _expenseRepository;
  final ExpenseTypeRepository _expenseTypeRepository;
  final LocationRepository _locationRepository;

  Future<UseCaseResult<ExpenseBreakdownReport>> execute({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final normalizedStart = start.toUtc();
    final normalizedEnd = end.toUtc();
    final trimmedLocation = _normalizeFilter(locationId);
    final trimmedType = _normalizeFilter(expenseTypeId);

    try {
      final expenses = await _expenseRepository.fetchByDateRange(
        start: normalizedStart,
        end: normalizedEnd,
        locationId: trimmedLocation,
        expenseTypeId: trimmedType,
      );
      if (expenses.isEmpty) {
        return UseCaseResult.success(
          const ExpenseBreakdownReport(
            totalAmount: 0,
            groups: <ExpenseBreakdownGroup>[],
          ),
        );
      }

      final totalAmount = _sumAmounts(expenses);
      final expenseTypes = await _expenseTypeRepository.fetchTypes(
        includeInactive: true,
      );
      final locations = await _locationRepository.fetchLocations(
        includeInactive: true,
      );
      final namesByType = {for (final type in expenseTypes) type.id: type.name};
      final locationNames = {
        for (final location in locations) location.id: location.name,
      };

      final accumulators = _groupExpenses(expenses);
      final groups =
          accumulators.entries
              .map(
                (entry) => _toGroup(
                  expenseTypeId: entry.key,
                  accumulator: entry.value,
                  totalAmount: totalAmount,
                  typeNames: namesByType,
                  locationNames: locationNames,
                ),
              )
              .toList()
            ..sort((a, b) => b.amount.compareTo(a.amount));

      return UseCaseResult.success(
        ExpenseBreakdownReport(
          totalAmount: totalAmount,
          groups: List.unmodifiable(groups),
        ),
      );
    } catch (error) {
      return UseCaseResult.failure('Unable to load expense breakdown: $error');
    }
  }

  Map<String, _ExpenseTypeAccumulator> _groupExpenses(List<Expense> expenses) {
    final groups = <String, _ExpenseTypeAccumulator>{};
    for (final expense in expenses) {
      final accumulator = groups.putIfAbsent(
        expense.expenseTypeId,
        _ExpenseTypeAccumulator.new,
      );
      accumulator.totalAmount += expense.amount;
      accumulator.locationTotals.update(
        expense.locationId,
        (value) => value + expense.amount,
        ifAbsent: () => expense.amount,
      );
    }
    return groups;
  }

  ExpenseBreakdownGroup _toGroup({
    required String expenseTypeId,
    required _ExpenseTypeAccumulator accumulator,
    required double totalAmount,
    required Map<String, String> typeNames,
    required Map<String, String> locationNames,
  }) {
    final typeName = typeNames[expenseTypeId] ?? 'Unknown type';
    final percentageOfTotal = totalAmount == 0
        ? 0.0
        : (accumulator.totalAmount / totalAmount) * 100;
    final locationShares =
        accumulator.locationTotals.entries
            .map(
              (entry) => LocationBreakdownShare(
                locationId: entry.key,
                locationName: locationNames[entry.key] ?? 'Unknown location',
                amount: entry.value,
                percentageOfGroup: accumulator.totalAmount == 0
                    ? 0.0
                    : (entry.value / accumulator.totalAmount) * 100,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));

    return ExpenseBreakdownGroup(
      expenseTypeId: expenseTypeId,
      expenseTypeName: typeName,
      amount: accumulator.totalAmount,
      percentageOfTotal: percentageOfTotal,
      locationShares: List.unmodifiable(locationShares),
    );
  }

  double _sumAmounts(List<Expense> expenses) {
    return expenses.fold<double>(0, (sum, expense) => sum + expense.amount);
  }

  String? _normalizeFilter(String? value) {
    if (value == null) {
      return null;
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}

class _ExpenseTypeAccumulator {
  double totalAmount = 0;
  final Map<String, double> locationTotals = {};
}
