import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';

class InMemoryExpenseRepository implements ExpenseRepository {
  final _expenses = <String, Expense>{};

  Future<void> seed(Expense expense) async {
    _expenses[expense.id] = expense;
  }

  @override
  Future<Expense> create(Expense expense) async {
    _expenses[expense.id] = expense;
    return expense;
  }

  @override
  Future<void> delete(String id) async {
    _expenses.remove(id);
  }

  @override
  Future<List<Expense>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
    int? limit,
    int? offset,
  }) async {
    final filtered =
        _expenses.values
            .where(
              (expense) =>
                  !expense.transactionDate.isBefore(start) &&
                  !expense.transactionDate.isAfter(end) &&
                  (locationId == null || expense.locationId == locationId) &&
                  (expenseTypeId == null ||
                      expense.expenseTypeId == expenseTypeId),
            )
            .toList()
          ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    final effectiveOffset = offset ?? 0;
    final effectiveLimit = limit ?? filtered.length;
    return filtered
        .skip(effectiveOffset)
        .take(effectiveLimit)
        .toList(growable: false);
  }

  @override
  Future<List<Expense>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) async {
    return _expenses.values
        .where(
          (expense) =>
              expense.locationId == locationId &&
              (start == null || !expense.transactionDate.isBefore(start)) &&
              (end == null || !expense.transactionDate.isAfter(end)),
        )
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
  }

  @override
  Future<List<Expense>> fetchByType(
    String expenseTypeId, {
    DateTime? start,
    DateTime? end,
  }) async {
    return _expenses.values
        .where(
          (expense) =>
              expense.expenseTypeId == expenseTypeId &&
              (start == null || !expense.transactionDate.isBefore(start)) &&
              (end == null || !expense.transactionDate.isAfter(end)),
        )
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
  }

  @override
  Future<Expense?> findById(String id) async {
    return _expenses[id];
  }

  @override
  Future<List<Expense>> fetchRecent({int limit = 20}) async {
    final sorted = _expenses.values.toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return sorted.take(limit).toList();
  }

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
  }) async {
    return _expenses.values
        .where(
          (expense) =>
              !expense.transactionDate.isBefore(start) &&
              !expense.transactionDate.isAfter(end) &&
              (locationId == null || expense.locationId == locationId) &&
              (expenseTypeId == null || expense.expenseTypeId == expenseTypeId),
        )
        .fold<double>(0, (total, expense) => total + expense.amount);
  }

  @override
  Future<Expense> update(Expense expense) async {
    if (!_expenses.containsKey(expense.id)) {
      throw StateError('Expense not found');
    }
    _expenses[expense.id] = expense;
    return expense;
  }
  @override
  Future<List<DailyTotal>> getDailyExpenseTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final filtered = _expenses.values.where(
      (expense) =>
          !expense.transactionDate.isBefore(start) &&
          !expense.transactionDate.isAfter(end),
    );
    final map = <DateTime, double>{};
    for (final expense in filtered) {
      final local = expense.transactionDate.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      map[day] = (map[day] ?? 0) + expense.amount;
    }
    return map.entries
        .map((e) => DailyTotal(date: e.key, amount: e.value))
        .toList();
  }

  @override
  Future<List<LocationTotal>> getLocationExpenseTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final filtered = _expenses.values.where(
      (expense) =>
          !expense.transactionDate.isBefore(start) &&
          !expense.transactionDate.isAfter(end),
    );
    final map = <String, double>{};
    for (final expense in filtered) {
      map[expense.locationId] = (map[expense.locationId] ?? 0) + expense.amount;
    }
    return map.entries
        .map((e) => LocationTotal(locationId: e.key, amount: e.value))
        .toList();
  }
}
