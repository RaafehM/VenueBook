import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';

import '../../support/in_memory_expense_repository.dart';
import '../../support/in_memory_location_repository.dart';
import '../../support/in_memory_owner_withdrawal_repository.dart';
import '../../support/in_memory_sale_repository.dart';

void main() {
  group('ProfitCalculatorService', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryOwnerWithdrawalRepository withdrawalRepository;
    late InMemoryLocationRepository locationRepository;
    late ProfitCalculatorService service;

    final start = DateTime.utc(2025, 1, 1);
    final end = DateTime.utc(2025, 1, 5, 23, 59, 59);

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

      await locationRepository.seed(
        _location(
          id: 'loc-a',
          name: 'Main Hall',
          shares: [
            OwnershipShare(
              id: 'share-a1',
              locationId: 'loc-a',
              ownerName: 'Owner A',
              accountOwnerId: 'owner-a',
              sharePercentage: 60,
              createdAt: start,
              updatedAt: start,
            ),
            OwnershipShare(
              id: 'share-a2',
              locationId: 'loc-a',
              ownerName: 'Owner B',
              accountOwnerId: 'owner-b',
              sharePercentage: 40,
              createdAt: start,
              updatedAt: start,
            ),
          ],
        ),
      );

      await locationRepository.seed(
        _location(
          id: 'loc-b',
          name: 'Roof Top',
          shares: [
            OwnershipShare(
              id: 'share-b1',
              locationId: 'loc-b',
              ownerName: 'Owner B',
              accountOwnerId: 'owner-b',
              sharePercentage: 50,
              createdAt: start,
              updatedAt: start,
            ),
            OwnershipShare(
              id: 'share-b2',
              locationId: 'loc-b',
              ownerName: 'Owner C',
              accountOwnerId: 'owner-c',
              sharePercentage: 50,
              createdAt: start,
              updatedAt: start,
            ),
          ],
        ),
      );
    });

    test('fails when start is after end', () async {
      final result = await service.calculate(start: end, end: start);
      expect(result.isSuccess, false);
      expect(result.error, contains('Start date'));
    });

    test('calculates totals, distributions, and daily profits', () async {
      await saleRepository.seed(
        _sale(
          id: 'sale-1',
          locationId: 'loc-a',
          amount: 4000,
          date: start.add(const Duration(days: 1)),
        ),
      );
      await saleRepository.seed(
        _sale(
          id: 'sale-2',
          locationId: 'loc-a',
          amount: 2000,
          date: start.add(const Duration(days: 2)),
        ),
      );
      await saleRepository.seed(
        _sale(
          id: 'sale-3',
          locationId: 'loc-b',
          amount: 2000,
          date: start.add(const Duration(days: 3)),
        ),
      );

      await expenseRepository.seed(
        _expense(
          id: 'expense-1',
          locationId: 'loc-a',
          amount: 2000,
          date: start.add(const Duration(days: 2)),
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-2',
          locationId: 'loc-b',
          amount: 1500,
          date: start.add(const Duration(days: 3)),
        ),
      );

      await withdrawalRepository.seed(
        _withdrawal(
          id: 'wd-1',
          ownerId: 'owner-a',
          amount: 1000,
          date: start.add(const Duration(days: 2)),
        ),
      );
      await withdrawalRepository.seed(
        _withdrawal(
          id: 'wd-2',
          ownerId: 'owner-b',
          amount: 500,
          date: start.add(const Duration(days: 4)),
        ),
      );

      final result = await service.calculate(start: start, end: end);
      expect(result.isSuccess, true);
      final report = result.data!;

      expect(report.totalSales, closeTo(8000, 0.001));
      expect(report.totalExpenses, closeTo(3500, 0.001));
      expect(report.periodProfit, closeTo(4500, 0.001));
      expect(report.totalWithdrawals, closeTo(1500, 0.001));
      expect(report.profitAfterWithdrawals, closeTo(3000, 0.001));
      expect(report.dailyProfits.length, 5);

      expect(report.locationBreakdowns, hasLength(2));
      final ownerA = report.ownerProfits.firstWhere(
        (entry) => entry.ownerName == 'Owner A',
      );
      final ownerB = report.ownerProfits.firstWhere(
        (entry) => entry.ownerName == 'Owner B',
      );
      final ownerC = report.ownerProfits.firstWhere(
        (entry) => entry.ownerName == 'Owner C',
      );

      expect(ownerA.amount, closeTo(1600, 0.01));
      expect(ownerA.withdrawals, closeTo(1000, 0.01));
      expect(ownerA.profitAfterWithdrawalsValue, closeTo(600, 0.01));
      expect(ownerB.amount, closeTo(1233.33, 0.01));
      expect(ownerB.withdrawals, closeTo(500, 0.01));
      expect(ownerB.profitAfterWithdrawalsValue, closeTo(733.33, 0.01));
      expect(ownerC.amount, closeTo(166.66, 0.01));
      expect(ownerC.withdrawals, closeTo(0, 0.01));
      expect(ownerC.profitAfterWithdrawalsValue, closeTo(166.66, 0.01));
      expect(report.undistributedProfit.abs(), lessThan(0.001));
    });

    test(
      'handles zero period profit by reporting undistributed losses',
      () async {
        await saleRepository.seed(
          _sale(id: 'sale-10', locationId: 'loc-a', amount: 1000, date: start),
        );
        await expenseRepository.seed(
          _expense(
            id: 'expense-10',
            locationId: 'loc-a',
            amount: 1000,
            date: start,
          ),
        );
        await withdrawalRepository.seed(
          _withdrawal(
            id: 'wd-10',
            ownerId: 'owner-a',
            amount: 200,
            date: start.add(const Duration(days: 1)),
          ),
        );

        final result = await service.calculate(start: start, end: end);
        expect(result.isSuccess, true);
        final report = result.data!;

        expect(report.periodProfit, closeTo(0, 0.001));
        expect(report.profitAfterWithdrawals, closeTo(-200, 0.001));
        expect(report.ownerProfits.every((entry) => entry.amount == 0), isTrue);
        expect(report.undistributedProfit, closeTo(-200, 0.001));
      },
    );

    test('distributes negative profit across owners', () async {
      await saleRepository.seed(
        _sale(id: 'sale-loss', locationId: 'loc-a', amount: 1000, date: start),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-loss',
          locationId: 'loc-a',
          amount: 1500,
          date: start,
        ),
      );

      final result = await service.calculate(start: start, end: end);
      expect(result.isSuccess, true);
      final report = result.data!;

      expect(report.periodProfit, closeTo(-500, 0.001));
      expect(report.totalWithdrawals, closeTo(0, 0.001));
      expect(report.profitAfterWithdrawals, closeTo(-500, 0.001));

      final ownerA = report.ownerProfits.firstWhere(
        (entry) => entry.ownerName == 'Owner A',
      );
      final ownerB = report.ownerProfits.firstWhere(
        (entry) => entry.ownerName == 'Owner B',
      );

      expect(ownerA.amount, closeTo(-300, 0.001));
      expect(ownerA.withdrawals, closeTo(0, 0.001));
      expect(ownerA.profitAfterWithdrawalsValue, closeTo(-300, 0.001));
      expect(ownerB.amount, closeTo(-200, 0.001));
      expect(ownerB.withdrawals, closeTo(0, 0.001));
      expect(ownerB.profitAfterWithdrawalsValue, closeTo(-200, 0.001));
      expect(report.undistributedProfit.abs(), lessThan(0.001));
    });

    test('calculates withdrawals per owner correctly', () async {
      await saleRepository.seed(
        _sale(
          id: 'sale-1',
          locationId: 'loc-a',
          amount: 10000,
          date: start.add(const Duration(days: 1)),
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-1',
          locationId: 'loc-a',
          amount: 2000,
          date: start.add(const Duration(days: 2)),
        ),
      );

      // Withdrawals are deducted from total profit before distribution
      // periodProfit = 8000, totalWithdrawals = 3500, profitAfterWithdrawals = 4500
      // Owner A has 60% share, so should get 2700 (4500 * 0.6)
      // Owner B has 40% share, so should get 1800 (4500 * 0.4)
      await withdrawalRepository.seed(
        _withdrawal(
          id: 'wd-a1',
          ownerId: 'owner-a',
          amount: 2000,
          date: start.add(const Duration(days: 3)),
        ),
      );
      await withdrawalRepository.seed(
        _withdrawal(
          id: 'wd-a2',
          ownerId: 'owner-a',
          amount: 1000,
          date: start.add(const Duration(days: 4)),
        ),
      );
      await withdrawalRepository.seed(
        _withdrawal(
          id: 'wd-b1',
          ownerId: 'owner-b',
          amount: 500,
          date: start.add(const Duration(days: 3)),
        ),
      );

      final result = await service.calculate(start: start, end: end);
      expect(result.isSuccess, true);
      final report = result.data!;

      expect(report.periodProfit, closeTo(8000, 0.001));
      expect(report.totalWithdrawals, closeTo(3500, 0.001));
      expect(report.profitAfterWithdrawals, closeTo(4500, 0.001));

      final ownerA = report.ownerProfits.firstWhere(
        (entry) => entry.ownerName == 'Owner A',
      );
      final ownerB = report.ownerProfits.firstWhere(
        (entry) => entry.ownerName == 'Owner B',
      );

      // Owner A: 2700 profit (60% of 4500) - 3000 withdrawals = -300 after withdrawals
      expect(ownerA.amount, closeTo(2700, 0.01));
      expect(ownerA.withdrawals, closeTo(3000, 0.01));
      expect(ownerA.profitAfterWithdrawalsValue, closeTo(-300, 0.01));

      // Owner B: 1800 profit (40% of 4500) - 500 withdrawals = 1300 after withdrawals
      expect(ownerB.amount, closeTo(1800, 0.01));
      expect(ownerB.withdrawals, closeTo(500, 0.01));
      expect(ownerB.profitAfterWithdrawalsValue, closeTo(1300, 0.01));
    });
  });
}

Location _location({
  required String id,
  required String name,
  required List<OwnershipShare> shares,
}) {
  final timestamp = DateTime.utc(2025, 1, 1);
  return Location(
    id: id,
    name: name,
    description: null,
    createdAt: timestamp,
    updatedAt: timestamp,
    ownershipShares: shares,
  );
}

Sale _sale({
  required String id,
  required String locationId,
  required double amount,
  required DateTime date,
}) {
  final timestamp = DateTime.utc(2025, 1, 1);
  return Sale(
    id: id,
    locationId: locationId,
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
  required String locationId,
  required double amount,
  required DateTime date,
}) {
  final timestamp = DateTime.utc(2025, 1, 1);
  return Expense(
    id: id,
    locationId: locationId,
    expenseTypeId: 'type',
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
  String? ownerId,
}) {
  final timestamp = DateTime.utc(2025, 1, 1);
  return OwnerWithdrawal(
    id: id,
    accountOwnerId: ownerId ?? 'owner',
    amount: amount,
    purpose: 'Test',
    withdrawalDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}
