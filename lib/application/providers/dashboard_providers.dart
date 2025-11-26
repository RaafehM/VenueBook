import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/domain/repositories/dashboard_report_repository.dart';
import 'package:venuebook/infrastructure/database/dashboard/sqlite_dashboard_report_repository.dart';

import 'account_owner_providers.dart';
import 'expense_providers.dart';
import 'location_providers.dart';
import 'sale_providers.dart';
import 'sales_category_providers.dart';

final dashboardReportRepositoryProvider = Provider<DashboardReportRepository>((
  ref,
) {
  final database = ref.watch(databaseProvider);
  return SqliteDashboardReportRepository(database);
});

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

final chartDataServiceProvider = Provider<ChartDataService>((ref) {
  return ChartDataService(
    dashboardReportRepository: ref.watch(dashboardReportRepositoryProvider),
    getExpenseBreakdownUseCase: ref.watch(getExpenseBreakdownUseCaseProvider),
    getTotalSalesForPeriodUseCase: ref.watch(
      getTotalSalesForPeriodUseCaseProvider,
    ),
    getTotalExpensesForPeriodUseCase: ref.watch(
      getTotalExpensesForPeriodUseCaseProvider,
    ),
  );
});
