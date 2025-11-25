import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';

import 'account_owner_providers.dart';
import 'expense_providers.dart';
import 'location_providers.dart';
import 'sale_providers.dart';
import 'sales_category_providers.dart';

final getTotalSalesForPeriodUseCaseProvider =
    Provider<GetTotalSalesForPeriodUseCase>((ref) {
      return GetTotalSalesForPeriodUseCase(ref.watch(saleRepositoryProvider));
    });

final getTotalExpensesForPeriodUseCaseProvider =
    Provider<GetTotalExpensesForPeriodUseCase>((ref) {
      return GetTotalExpensesForPeriodUseCase(
        ref.watch(expenseRepositoryProvider),
      );
    });

final getTotalWithdrawalsForPeriodUseCaseProvider =
    Provider<GetTotalWithdrawalsForPeriodUseCase>((ref) {
      return GetTotalWithdrawalsForPeriodUseCase(
        ref.watch(ownerWithdrawalRepositoryProvider),
      );
    });

final getNetProfitForPeriodUseCaseProvider =
    Provider<GetNetProfitForPeriodUseCase>((_) {
      return GetNetProfitForPeriodUseCase();
    });

final getProfitAfterWithdrawalsUseCaseProvider =
    Provider<GetProfitAfterWithdrawalsUseCase>((_) {
      return GetProfitAfterWithdrawalsUseCase();
    });

final getExpenseBreakdownUseCaseProvider = Provider<GetExpenseBreakdownUseCase>(
  (ref) {
    return GetExpenseBreakdownUseCase(
      ref.watch(expenseRepositoryProvider),
      ref.watch(expenseTypeRepositoryProvider),
    );
  },
);

final getRecentTransactionsUseCaseProvider =
    Provider<GetRecentTransactionsUseCase>((ref) {
      return GetRecentTransactionsUseCase(
        ref.watch(saleRepositoryProvider),
        ref.watch(expenseRepositoryProvider),
      );
    });

final profitCalculatorServiceProvider = Provider<ProfitCalculatorService>((
  ref,
) {
  return ProfitCalculatorService(
    saleRepository: ref.watch(saleRepositoryProvider),
    expenseRepository: ref.watch(expenseRepositoryProvider),
    ownerWithdrawalRepository: ref.watch(ownerWithdrawalRepositoryProvider),
    locationRepository: ref.watch(locationRepositoryProvider),
  );
});

final chartDataServiceProvider = Provider<ChartDataService>((ref) {
  return ChartDataService(
    getSalesByDateRangeUseCase: ref.watch(getSalesByDateRangeUseCaseProvider),
    getExpensesByDateRangeUseCase: ref.watch(
      getExpensesByDateRangeUseCaseProvider,
    ),
    getExpenseBreakdownUseCase: ref.watch(getExpenseBreakdownUseCaseProvider),
    getLocationsUseCase: ref.watch(getLocationsUseCaseProvider),
    getSalesCategoriesUseCase: ref.watch(getSalesCategoriesUseCaseProvider),
  );
});
