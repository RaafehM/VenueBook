import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/entities/sale.dart';

import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_expense_type_repository.dart';
import '../../../support/in_memory_owner_withdrawal_repository.dart';
import '../../../support/in_memory_sale_repository.dart';

void main() {
  group('Dashboard use cases', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryExpenseTypeRepository expenseTypeRepository;
    late InMemoryOwnerWithdrawalRepository withdrawalRepository;

    final now = DateTime.utc(2025, 1, 15);
    final start = DateTime.utc(2025, 1, 1);
    final end = DateTime.utc(2025, 1, 31, 23, 59, 59);

    setUp(() async {
      saleRepository = InMemorySaleRepository();
      expenseRepository = InMemoryExpenseRepository();
      expenseTypeRepository = InMemoryExpenseTypeRepository([
        ExpenseType(
          id: 'salary',
          name: 'Salary',
          createdAt: now,
          updatedAt: now,
        ),
        ExpenseType(
          id: 'rent',
          name: 'Rent',
          createdAt: now,
          updatedAt: now,
        ),
      ]);
      withdrawalRepository = InMemoryOwnerWithdrawalRepository();

      await saleRepository.seed(
        _sale(id: 'sale-1', amount: 5000, date: DateTime.utc(2025, 1, 5)),
      );
      await saleRepository.seed(
        _sale(id: 'sale-2', amount: 2500, date: DateTime.utc(2025, 1, 12)),
      );

      await expenseRepository.seed(
        _expense(
          id: 'expense-1',
          amount: 2000,
          typeId: 'salary',
          date: DateTime.utc(2025, 1, 6),
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-2',
          amount: 1000,
          typeId: 'rent',
          date: DateTime.utc(2025, 1, 8),
        ),
      );

      await withdrawalRepository.seed(
        _withdrawal(
          id: 'wd-1',
          amount: 1200,
          date: DateTime.utc(2025, 1, 10),
        ),
      );
    });

    test('GetTotalSalesForPeriodUseCase sums sales within range', () async {
      final useCase = GetTotalSalesForPeriodUseCase(saleRepository);
      final result = await useCase.execute(start: start, end: end);
      expect(result.isSuccess, true);
      expect(result.data, closeTo(7500, 0.001));
    });

    test('GetTotalSalesForPeriodUseCase validates date ordering', () async {
      final useCase = GetTotalSalesForPeriodUseCase(saleRepository);
      final result = await useCase.execute(
        start: end,
        end: start,
      );
      expect(result.isSuccess, false);
    });

    test('GetTotalExpensesForPeriodUseCase sums expenses', () async {
      final useCase = GetTotalExpensesForPeriodUseCase(expenseRepository);
      final result = await useCase.execute(start: start, end: end);
      expect(result.isSuccess, true);
      expect(result.data, closeTo(3000, 0.001));
    });

    test('GetTotalWithdrawalsForPeriodUseCase sums withdrawals', () async {
      final useCase =
          GetTotalWithdrawalsForPeriodUseCase(withdrawalRepository);
      final result = await useCase.execute(start: start, end: end);
      expect(result.isSuccess, true);
      expect(result.data, closeTo(1200, 0.001));
    });

    test('GetNetProfitForPeriodUseCase computes difference', () {
      final useCase = GetNetProfitForPeriodUseCase();
      final result = useCase.execute(
        totalSales: 7500,
        totalExpenses: 3000,
      );
      expect(result.isSuccess, true);
      expect(result.data, 4500);
    });

    test('GetProfitAfterWithdrawalsUseCase subtracts withdrawals', () {
      final useCase = GetProfitAfterWithdrawalsUseCase();
      final result = useCase.execute(
        netProfit: 4500,
        totalWithdrawals: 1200,
      );
      expect(result.isSuccess, true);
      expect(result.data, 3300);
    });

    test('GetExpenseBreakdownUseCase aggregates by type', () async {
      final useCase = GetExpenseBreakdownUseCase(
        expenseRepository,
        expenseTypeRepository,
      );
      final result = await useCase.execute(start: start, end: end);
      expect(result.isSuccess, true);
      expect(result.data, isNotEmpty);
      expect(result.data!.first.expenseTypeName, 'Salary');
      expect(result.data!.first.amount, 2000);
    });

    test('GetRecentTransactionsUseCase merges sales and expenses', () async {
      final useCase = GetRecentTransactionsUseCase(
        saleRepository,
        expenseRepository,
      );
      final result = await useCase.execute(limit: 3);
      expect(result.isSuccess, true);
      expect(result.data, hasLength(3));
      expect(result.data!.first.type, DashboardTransactionType.sale);
    });

    test('GetRecentTransactionsUseCase validates limit', () async {
      final useCase = GetRecentTransactionsUseCase(
        saleRepository,
        expenseRepository,
      );
      final result = await useCase.execute(limit: 0);
      expect(result.isSuccess, false);
    });
  });
}

Sale _sale({
  required String id,
  required double amount,
  required DateTime date,
}) {
  final timestamp = DateTime.utc(2025, 1, 1);
  return Sale(
    id: id,
    locationId: 'loc-1',
    amount: amount,
    categoryId: null,
    notes: null,
    transactionDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

Expense _expense({
  required String id,
  required double amount,
  required String typeId,
  required DateTime date,
}) {
  final timestamp = DateTime.utc(2025, 1, 1);
  return Expense(
    id: id,
    locationId: 'loc-1',
    expenseTypeId: typeId,
    amount: amount,
    description: 'Test expense',
    transactionDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

OwnerWithdrawal _withdrawal({
  required String id,
  required double amount,
  required DateTime date,
}) {
  final timestamp = DateTime.utc(2025, 1, 1);
  return OwnerWithdrawal(
    id: id,
    accountOwnerId: 'owner-1',
    amount: amount,
    purpose: 'Test purpose',
    withdrawalDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

