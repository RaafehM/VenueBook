import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/owner_withdrawal_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';

/// Aggregated bucket representing the total spend for a single expense type
/// within a requested dashboard range.
class ExpenseBreakdownEntry {
  const ExpenseBreakdownEntry({
    required this.expenseTypeId,
    required this.expenseTypeName,
    required this.amount,
  });

  final String expenseTypeId;
  final String expenseTypeName;
  final double amount;
}

/// Normalized transaction summary used to render the recent activity list on
/// the dashboard without leaking domain entities into the presentation layer.
class DashboardTransaction {
  DashboardTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.locationId,
    required this.date,
    this.categoryOrTypeId,
    this.description,
  });

  final String id;
  final DashboardTransactionType type;
  final double amount;
  final String locationId;
  final DateTime date;
  final String? categoryOrTypeId;
  final String? description;
}

enum DashboardTransactionType { sale, expense }

class GetTotalSalesForPeriodUseCase {
  GetTotalSalesForPeriodUseCase(this._repository);

  final SaleRepository _repository;

  Future<UseCaseResult<double>> execute({
    required DateTime start,
    required DateTime end,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final total = await _repository.sumByDateRange(
      start: start.toUtc(),
      end: end.toUtc(),
    );
    return UseCaseResult.success(total);
  }
}

class GetTotalExpensesForPeriodUseCase {
  GetTotalExpensesForPeriodUseCase(this._repository);

  final ExpenseRepository _repository;

  Future<UseCaseResult<double>> execute({
    required DateTime start,
    required DateTime end,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final total = await _repository.sumByDateRange(
      start: start.toUtc(),
      end: end.toUtc(),
    );
    return UseCaseResult.success(total);
  }
}

class GetTotalWithdrawalsForPeriodUseCase {
  GetTotalWithdrawalsForPeriodUseCase(this._repository);

  final OwnerWithdrawalRepository _repository;

  Future<UseCaseResult<double>> execute({
    required DateTime start,
    required DateTime end,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final total = await _repository.sumByDateRange(
      start: start.toUtc(),
      end: end.toUtc(),
    );
    return UseCaseResult.success(total);
  }
}

class GetNetProfitForPeriodUseCase {
  UseCaseResult<double> execute({
    required double totalSales,
    required double totalExpenses,
  }) {
    if (!_isFinite(totalSales) || !_isFinite(totalExpenses)) {
      return UseCaseResult.failure(
        'Totals must be finite numbers to calculate net profit.',
      );
    }
    return UseCaseResult.success(totalSales - totalExpenses);
  }
}

class GetProfitAfterWithdrawalsUseCase {
  UseCaseResult<double> execute({
    required double netProfit,
    required double totalWithdrawals,
  }) {
    if (!_isFinite(netProfit) || !_isFinite(totalWithdrawals)) {
      return UseCaseResult.failure(
        'Values must be finite numbers to calculate profit after withdrawals.',
      );
    }
    return UseCaseResult.success(netProfit - totalWithdrawals);
  }
}

class GetExpenseBreakdownUseCase {
  GetExpenseBreakdownUseCase(
    this._expenseRepository,
    this._expenseTypeRepository,
  );

  final ExpenseRepository _expenseRepository;
  final ExpenseTypeRepository _expenseTypeRepository;

  Future<UseCaseResult<List<ExpenseBreakdownEntry>>> execute({
    required DateTime start,
    required DateTime end,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final normalizedStart = start.toUtc();
    final normalizedEnd = end.toUtc();
    final expenses = await _expenseRepository.fetchByDateRange(
      start: normalizedStart,
      end: normalizedEnd,
    );
    if (expenses.isEmpty) {
      return UseCaseResult.success(const <ExpenseBreakdownEntry>[]);
    }

    final totalsByType = <String, double>{};
    for (final expense in expenses) {
      totalsByType.update(
        expense.expenseTypeId,
        (current) => current + expense.amount,
        ifAbsent: () => expense.amount,
      );
    }

    final expenseTypes = await _expenseTypeRepository.fetchTypes(
      includeInactive: true,
    );
    final namesById = {for (final type in expenseTypes) type.id: type.name};

    final breakdown =
        totalsByType.entries
            .map(
              (entry) => ExpenseBreakdownEntry(
                expenseTypeId: entry.key,
                expenseTypeName: namesById[entry.key] ?? 'Unknown type',
                amount: entry.value,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));

    return UseCaseResult.success(List.unmodifiable(breakdown));
  }
}

class GetRecentTransactionsUseCase {
  GetRecentTransactionsUseCase(this._saleRepository, this._expenseRepository);

  final SaleRepository _saleRepository;
  final ExpenseRepository _expenseRepository;

  Future<UseCaseResult<List<DashboardTransaction>>> execute({
    int limit = 5,
  }) async {
    if (limit <= 0) {
      return UseCaseResult.failure('Limit must be greater than zero.');
    }
    final salesFuture = _saleRepository.fetchRecent(limit: limit);
    final expensesFuture = _expenseRepository.fetchRecent(limit: limit);

    final sales = await salesFuture;
    final expenses = await expensesFuture;

    final mapped = <DashboardTransaction>[
      for (final sale in sales)
        DashboardTransaction(
          id: sale.id,
          type: DashboardTransactionType.sale,
          amount: sale.amount,
          locationId: sale.locationId,
          date: sale.transactionDate,
          categoryOrTypeId: sale.categoryId,
          description: sale.notes,
        ),
      for (final expense in expenses)
        DashboardTransaction(
          id: expense.id,
          type: DashboardTransactionType.expense,
          amount: expense.amount,
          locationId: expense.locationId,
          date: expense.transactionDate,
          categoryOrTypeId: expense.expenseTypeId,
          description: expense.description,
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));

    return UseCaseResult.success(
      List.unmodifiable(mapped.take(limit).toList()),
    );
  }
}

bool _isFinite(double value) => value.isFinite;
