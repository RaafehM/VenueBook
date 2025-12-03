import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/entities/sale.dart';

import '../../support/in_memory_expense_repository.dart';
import '../../support/in_memory_location_repository.dart';
import '../../support/in_memory_owner_withdrawal_repository.dart';
import '../../support/in_memory_sale_repository.dart';

void main() {
  group('ProfitCalculatorService user story', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryOwnerWithdrawalRepository withdrawalRepository;
    late InMemoryLocationRepository locationRepository;
    late ProfitCalculatorService service;

    setUp(() async {
      saleRepository = InMemorySaleRepository();
      expenseRepository = InMemoryExpenseRepository();
      withdrawalRepository = InMemoryOwnerWithdrawalRepository();
      locationRepository = InMemoryLocationRepository();
      service = ProfitCalculatorService(
        saleRepository: saleRepository,
        expenseRepository: expenseRepository,
        ownerWithdrawalRepository: withdrawalRepository,
        locationRepository: locationRepository,
      );

      final now = DateTime.utc(2025, 11, 20);
      await locationRepository.seed(
        Location(
          id: 'loc-1',
          name: 'Downtown',
          description: 'Main shop',
          createdAt: now,
          updatedAt: now,
          ownershipShares: [
            OwnershipShare(
              id: 'share-1',
              locationId: 'loc-1',
              ownerName: 'Owner',
              sharePercentage: 100,
              createdAt: now,
              updatedAt: now,
              accountOwnerId: 'owner-1',
            ),
          ],
        ),
      );

      Future<void> addSale(String id, double amount, DateTime date) async {
        await saleRepository.create(
          Sale(
            id: id,
            locationId: 'loc-1',
            amount: amount,
            transactionDate: date,
            createdAt: date,
            updatedAt: date,
          ),
        );
      }

      Future<void> addExpense(String id, double amount, DateTime date) async {
        await expenseRepository.create(
          Expense(
            id: id,
            locationId: 'loc-1',
            expenseTypeId: 'type-1',
            amount: amount,
            description: 'Story expense',
            transactionDate: date,
            createdAt: date,
            updatedAt: date,
          ),
        );
      }

      Future<void> addWithdrawal(
        String id,
        double amount,
        DateTime date,
      ) async {
        await withdrawalRepository.create(
          OwnerWithdrawal(
            id: id,
            accountOwnerId: 'owner-1',
            amount: amount,
            purpose: 'Owner draw',
            withdrawalDate: date,
            createdAt: date,
            updatedAt: date,
          ),
        );
      }

      await addSale('sale-1', 1000, DateTime.utc(2025, 11, 20));
      await addSale('sale-2', 1200, DateTime.utc(2025, 11, 21));
      await addSale('sale-3', 800, DateTime.utc(2025, 11, 22));

      await addExpense('exp-1', 300, DateTime.utc(2025, 11, 20));
      await addExpense('exp-2', 400, DateTime.utc(2025, 11, 21));
      await addExpense('exp-3', 200, DateTime.utc(2025, 11, 22));

      await addWithdrawal('wd-1', 250, DateTime.utc(2025, 11, 21));
    });

    test('calculates totals for a week of activity', () async {
      final result = await service.calculate(
        start: DateTime.utc(2025, 11, 20),
        end: DateTime.utc(2025, 11, 22),
      );

      expect(result.isSuccess, true);
      final summary = result.data!;
      expect(summary.totalSales, 3000);
      expect(summary.totalExpenses, 900);
      expect(summary.periodProfit, 2100);
      expect(summary.totalWithdrawals, 250);
      expect(summary.profitAfterWithdrawals, 1850);

      expect(summary.dailyProfits.length, 3);
      expect(summary.dailyProfits.first.totalSales, 1000);
      expect(summary.dailyProfits.first.totalExpenses, 300);
    });
  });
}
