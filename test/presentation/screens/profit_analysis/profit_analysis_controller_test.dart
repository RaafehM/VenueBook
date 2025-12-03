import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/presentation/screens/profit_analysis/profit_analysis_controller.dart';

import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_location_repository.dart';
import '../../../support/in_memory_owner_withdrawal_repository.dart';
import '../../../support/in_memory_sale_repository.dart';

void main() {
  group('ProfitAnalysisController', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryOwnerWithdrawalRepository withdrawalRepository;
    late InMemoryLocationRepository locationRepository;
    late ProfitCalculatorService service;
    late ProfitAnalysisController controller;
    late DateTimeRange januaryRange;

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
      controller = ProfitAnalysisController(profitCalculatorService: service);

      januaryRange = DateTimeRange(
        start: DateTime.utc(2025, 1, 1),
        end: DateTime.utc(2025, 1, 31, 23, 59, 59, 999),
      );

      await locationRepository.seed(
        _location(
          id: 'loc-1',
          name: 'Downtown',
          shares: [
            OwnershipShare(
              id: 'share-1',
              locationId: 'loc-1',
              ownerName: 'Owner A',
              accountOwnerId: 'owner-a',
              sharePercentage: 60,
              createdAt: DateTime.utc(2025, 1, 1),
              updatedAt: DateTime.utc(2025, 1, 1),
            ),
            OwnershipShare(
              id: 'share-2',
              locationId: 'loc-1',
              ownerName: 'Owner B',
              accountOwnerId: 'owner-b',
              sharePercentage: 40,
              createdAt: DateTime.utc(2025, 1, 1),
              updatedAt: DateTime.utc(2025, 1, 1),
            ),
          ],
        ),
      );

      await saleRepository.seed(
        _sale(
          id: 'sale-1',
          locationId: 'loc-1',
          amount: 3000,
          date: DateTime.utc(2025, 1, 10),
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-1',
          locationId: 'loc-1',
          amount: 1200,
          date: DateTime.utc(2025, 1, 12),
        ),
      );
      await withdrawalRepository.seed(
        _withdrawal(
          id: 'wd-1',
          ownerId: 'owner-a',
          amount: 500,
          date: DateTime.utc(2025, 1, 15),
        ),
      );
    });

    test('refresh populates summary and view rows', () async {
      await controller.setCustomRange(januaryRange);
      final state = controller.state;

      expect(state.summary.totalSales, closeTo(3000, 0.001));
      expect(state.summary.totalExpenses, closeTo(1200, 0.001));
      expect(state.summary.grossProfit, closeTo(1800, 0.001));
      expect(state.summary.totalWithdrawals, closeTo(500, 0.001));
      expect(state.summary.netProfit, closeTo(1300, 0.001));

      expect(state.locations, hasLength(1));
      final locationRow = state.locations.first;
      expect(locationRow.ownerAllocations, hasLength(2));
      expect(locationRow.distributableProfit, closeTo(1300, 0.001));

      expect(state.ownerShares, hasLength(2));
      final ownerA = state.ownerShares.firstWhere((row) => row.ownerName == 'Owner A');
      expect(ownerA.ownerName, equals('Owner A'));
      // Owner A gets 60% of 1300 (profit after withdrawals) = 780
      expect(ownerA.amount, closeTo(780, 0.01));
      expect(ownerA.withdrawals, closeTo(500, 0.001));
      expect(ownerA.profitAfterWithdrawalsValue, closeTo(280, 0.001)); // 780 - 500
      expect(state.chartEntries, isEmpty);
    });

    test('applyQuickRange updates preset range deterministically', () async {
      // May 15, 2025 is a Thursday, so the week starts on Monday, May 12
      final referenceDate = DateTime(2025, 5, 15, 12);
      await controller.applyQuickRange(
        ProfitAnalysisQuickRange.week,
        currentDate: referenceDate,
      );

      final state = controller.state;
      expect(state.quickRange, ProfitAnalysisQuickRange.week);
      // Calendar week: Monday (May 12) to Sunday (May 18)
      expect(state.range.start, DateTime(2025, 5, 12));
      expect(state.range.end, DateTime(2025, 5, 18, 23, 59, 59, 999));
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
    expenseTypeId: 'type-1',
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
    purpose: 'Test withdrawal',
    withdrawalDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}
