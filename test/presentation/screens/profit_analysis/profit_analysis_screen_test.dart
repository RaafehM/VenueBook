import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/profit_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';
import 'package:venuebook/presentation/screens/profit_analysis/profit_analysis_screen.dart';

import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_location_repository.dart';
import '../../../support/in_memory_owner_withdrawal_repository.dart';
import '../../../support/in_memory_sale_repository.dart';

void main() {
  testWidgets('renders summary and breakdown data', (tester) async {
    final stubService = _StubProfitCalculatorService()
      ..result = UseCaseResult.success(_sampleResult());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profitCalculatorServiceProvider.overrideWith((ref) => stubService),
        ],
        child: const MaterialApp(home: ProfitAnalysisScreen()),
      ),
    );

    // allow controller.refresh to complete
    await tester.pumpAndSettle();

    expect(find.text('Profit Analysis'), findsOneWidget);
    expect(find.text('Net Profit'), findsWidgets);
    expect(find.text('2000.00 AED'), findsWidgets);
  });

  testWidgets('owner totals are collapsible with location breakdowns', (tester) async {
    final stubService = _StubProfitCalculatorService()
      ..result = UseCaseResult.success(_sampleResultWithWithdrawals());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profitCalculatorServiceProvider.overrideWith((ref) => stubService),
        ],
        child: const MaterialApp(home: ProfitAnalysisScreen()),
      ),
    );

    await tester.pumpAndSettle();

    // Switch to Details tab
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();

    // Verify owner totals card exists
    expect(find.text('Owner Totals'), findsOneWidget);
    
    // Verify owner names are shown (collapsed state)
    expect(find.text('Owner A'), findsWidgets);
    expect(find.text('Owner B'), findsOneWidget);

    // Tap on Owner A expansion tile to expand
    final ownerAExpansion = find.text('Owner A').first;
    await tester.tap(ownerAExpansion);
    await tester.pumpAndSettle();

    // Verify expanded content shows location breakdowns
    expect(find.text('Profit by Location'), findsOneWidget);
    // Downtown appears in both location breakdown and owner totals, so we check for at least one
    expect(find.text('Downtown'), findsWidgets);
    expect(find.text('Uptown'), findsWidgets);
    
    // Verify withdrawals and profit calculations are shown
    expect(find.text('Profit Before Withdrawals'), findsOneWidget);
    expect(find.text('Withdrawals'), findsOneWidget);
    expect(find.text('Profit After Withdrawals'), findsOneWidget);
  });
}

class _StubProfitCalculatorService extends ProfitCalculatorService {
  _StubProfitCalculatorService()
    : super(
        saleRepository: InMemorySaleRepository(),
        expenseRepository: InMemoryExpenseRepository(),
        ownerWithdrawalRepository: InMemoryOwnerWithdrawalRepository(),
        locationRepository: InMemoryLocationRepository(),
      );

  late UseCaseResult<ProfitCalculationResult> result;

  @override
  Future<UseCaseResult<ProfitCalculationResult>> calculate({
    required DateTime start,
    required DateTime end,
  }) async {
    return result;
  }
}

ProfitCalculationResult _sampleResult() {
  return ProfitCalculationResult(
    start: DateTime.utc(2025, 1, 1),
    end: DateTime.utc(2025, 1, 31, 23, 59, 59, 999),
    totalSales: 5000,
    totalExpenses: 2000,
    periodProfit: 3000,
    totalWithdrawals: 1000,
    profitAfterWithdrawals: 2000,
    dailyProfits: const [],
    locationBreakdowns: const [
      LocationProfitBreakdown(
        locationId: 'loc-1',
        locationName: 'Downtown',
        totalSales: 3000,
        totalExpenses: 1200,
        netProfit: 1800,
        adjustedProfit: 1200,
        ownerAllocations: [
          OwnerShareAllocation(
            ownerName: 'Owner A',
            percentage: 60,
            amount: 720,
          ),
          OwnerShareAllocation(
            ownerName: 'Owner B',
            percentage: 40,
            amount: 480,
          ),
        ],
      ),
      LocationProfitBreakdown(
        locationId: 'loc-2',
        locationName: 'Uptown',
        totalSales: 2000,
        totalExpenses: 800,
        netProfit: 1200,
        adjustedProfit: 800,
        ownerAllocations: [
          OwnerShareAllocation(
            ownerName: 'Owner A',
            percentage: 50,
            amount: 400,
          ),
          OwnerShareAllocation(
            ownerName: 'Owner C',
            percentage: 50,
            amount: 400,
          ),
        ],
      ),
    ],
    ownerProfits: const [
      OwnerProfitShare(ownerName: 'Owner A', amount: 1120),
      OwnerProfitShare(ownerName: 'Owner B', amount: 480),
      OwnerProfitShare(ownerName: 'Owner C', amount: 400),
    ],
    undistributedProfit: 0,
  );
}

ProfitCalculationResult _sampleResultWithWithdrawals() {
  return ProfitCalculationResult(
    start: DateTime.utc(2025, 1, 1),
    end: DateTime.utc(2025, 1, 31, 23, 59, 59, 999),
    totalSales: 5000,
    totalExpenses: 2000,
    periodProfit: 3000,
    totalWithdrawals: 500,
    profitAfterWithdrawals: 2500,
    dailyProfits: const [],
    locationBreakdowns: const [
      LocationProfitBreakdown(
        locationId: 'loc-1',
        locationName: 'Downtown',
        totalSales: 3000,
        totalExpenses: 1200,
        netProfit: 1800,
        adjustedProfit: 1500,
        ownerAllocations: [
          OwnerShareAllocation(
            ownerName: 'Owner A',
            accountOwnerId: 'owner-a',
            percentage: 60,
            amount: 900,
          ),
          OwnerShareAllocation(
            ownerName: 'Owner B',
            accountOwnerId: 'owner-b',
            percentage: 40,
            amount: 600,
          ),
        ],
      ),
      LocationProfitBreakdown(
        locationId: 'loc-2',
        locationName: 'Uptown',
        totalSales: 2000,
        totalExpenses: 800,
        netProfit: 1200,
        adjustedProfit: 1000,
        ownerAllocations: [
          OwnerShareAllocation(
            ownerName: 'Owner A',
            accountOwnerId: 'owner-a',
            percentage: 50,
            amount: 500,
          ),
          OwnerShareAllocation(
            ownerName: 'Owner C',
            accountOwnerId: 'owner-c',
            percentage: 50,
            amount: 500,
          ),
        ],
      ),
    ],
    ownerProfits: const [
      OwnerProfitShare(
        ownerName: 'Owner A',
        accountOwnerId: 'owner-a',
        amount: 1400,
        withdrawals: 300,
        profitAfterWithdrawals: 1100,
      ),
      OwnerProfitShare(
        ownerName: 'Owner B',
        accountOwnerId: 'owner-b',
        amount: 600,
        withdrawals: 0,
      ),
      OwnerProfitShare(
        ownerName: 'Owner C',
        accountOwnerId: 'owner-c',
        amount: 500,
        withdrawals: 200,
        profitAfterWithdrawals: 300,
      ),
    ],
    undistributedProfit: 0,
  );
}
