import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/sale.dart';

/// Contract for persisting and querying expenses.
abstract class ExpenseRepository {
  Future<Expense> create(Expense expense);

  Future<Expense> update(Expense expense);

  Future<void> delete(String id);

  Future<Expense?> findById(String id);

  Future<List<Expense>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
    int? limit,
    int? offset,
  });

  Future<List<Expense>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  });

  Future<List<Expense>> fetchByType(
    String expenseTypeId, {
    DateTime? start,
    DateTime? end,
  });

  Future<List<Expense>> fetchRecent({int limit = 20});

  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
  });

  Future<List<DailyTotal>> getDailyExpenseTotals({
    required DateTime start,
    required DateTime end,
  });

  Future<List<LocationTotal>> getLocationExpenseTotals({
    required DateTime start,
    required DateTime end,
  });
}
