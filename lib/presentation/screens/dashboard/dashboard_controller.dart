import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/dashboard_providers.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

class DashboardState {
  const DashboardState({
    required this.range,
    required this.quickRange,
    required this.isLoading,
    required this.summary,
    required this.expenseBreakdown,
    required this.transactions,
    required this.locationNames,
    required this.expenseTypeNames,
    this.errorMessage,
  });

  factory DashboardState.initial() => DashboardState(
        range: _initialRange(),
        quickRange: DashboardQuickRange.month,
        isLoading: false,
        summary: DashboardSummaryData.zero(),
        expenseBreakdown: const [],
        transactions: const [],
        locationNames: const {},
        expenseTypeNames: const {},
      );

  final DateTimeRange range;
  final DashboardQuickRange quickRange;
  final bool isLoading;
  final DashboardSummaryData summary;
  final List<ExpenseBreakdownEntry> expenseBreakdown;
  final List<DashboardTransactionViewData> transactions;
  final Map<String, String> locationNames;
  final Map<String, String> expenseTypeNames;
  final String? errorMessage;

  DashboardState copyWith({
    DateTimeRange? range,
    DashboardQuickRange? quickRange,
    bool? isLoading,
    DashboardSummaryData? summary,
    List<ExpenseBreakdownEntry>? expenseBreakdown,
    List<DashboardTransactionViewData>? transactions,
    Map<String, String>? locationNames,
    Map<String, String>? expenseTypeNames,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      range: range ?? this.range,
      quickRange: quickRange ?? this.quickRange,
      isLoading: isLoading ?? this.isLoading,
      summary: summary ?? this.summary,
      expenseBreakdown: expenseBreakdown ?? this.expenseBreakdown,
      transactions: transactions ?? this.transactions,
      locationNames: locationNames ?? this.locationNames,
      expenseTypeNames: expenseTypeNames ?? this.expenseTypeNames,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DashboardSummaryData {
  const DashboardSummaryData({
    required this.totalSales,
    required this.totalExpenses,
    required this.netProfit,
    required this.totalWithdrawals,
    required this.profitAfterWithdrawals,
  });

  factory DashboardSummaryData.zero() => const DashboardSummaryData(
        totalSales: 0,
        totalExpenses: 0,
        netProfit: 0,
        totalWithdrawals: 0,
        profitAfterWithdrawals: 0,
      );

  final double totalSales;
  final double totalExpenses;
  final double netProfit;
  final double totalWithdrawals;
  final double profitAfterWithdrawals;
}

class DashboardTransactionViewData {
  DashboardTransactionViewData({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.locationName,
    required this.contextLabel,
    this.description,
  });

  final String id;
  final DashboardTransactionType type;
  final double amount;
  final DateTime date;
  final String locationName;
  final String contextLabel;
  final String? description;
}

enum DashboardQuickRange { today, week, month, quarter, year, custom }

class DashboardController extends StateNotifier<DashboardState> {
  DashboardController({
    required this.getTotalSalesForPeriodUseCase,
    required this.getTotalExpensesForPeriodUseCase,
    required this.getTotalWithdrawalsForPeriodUseCase,
    required this.getNetProfitForPeriodUseCase,
    required this.getProfitAfterWithdrawalsUseCase,
    required this.getExpenseBreakdownUseCase,
    required this.getRecentTransactionsUseCase,
    required this.locationRepository,
    required this.expenseTypeRepository,
  }) : super(DashboardState.initial());

  final GetTotalSalesForPeriodUseCase getTotalSalesForPeriodUseCase;
  final GetTotalExpensesForPeriodUseCase getTotalExpensesForPeriodUseCase;
  final GetTotalWithdrawalsForPeriodUseCase getTotalWithdrawalsForPeriodUseCase;
  final GetNetProfitForPeriodUseCase getNetProfitForPeriodUseCase;
  final GetProfitAfterWithdrawalsUseCase getProfitAfterWithdrawalsUseCase;
  final GetExpenseBreakdownUseCase getExpenseBreakdownUseCase;
  final GetRecentTransactionsUseCase getRecentTransactionsUseCase;
  final LocationRepository locationRepository;
  final ExpenseTypeRepository expenseTypeRepository;

  bool _initialized = false;

  Future<void> ensureLoaded() async {
    if (_initialized) {
      return;
    }
    await refresh();
    _initialized = true;
  }

  Future<void> refresh() async {
    final selectedRange = state.range;
    final start = selectedRange.start;
    final end = selectedRange.end;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final locationsFuture = locationRepository.fetchLocations(
        includeInactive: true,
      );
      final expenseTypesFuture = expenseTypeRepository.fetchTypes(
        includeInactive: true,
      );

      final salesResult = await getTotalSalesForPeriodUseCase.execute(
        start: start,
        end: end,
      );
      if (!salesResult.isSuccess) {
        _emitError(salesResult.error!);
        return;
      }

      final expensesResult = await getTotalExpensesForPeriodUseCase.execute(
        start: start,
        end: end,
      );
      if (!expensesResult.isSuccess) {
        _emitError(expensesResult.error!);
        return;
      }

      final netProfitResult = getNetProfitForPeriodUseCase.execute(
        totalSales: salesResult.data!,
        totalExpenses: expensesResult.data!,
      );
      if (!netProfitResult.isSuccess) {
        _emitError(netProfitResult.error!);
        return;
      }

      final withdrawalsResult =
          await getTotalWithdrawalsForPeriodUseCase.execute(
        start: start,
        end: end,
      );
      if (!withdrawalsResult.isSuccess) {
        _emitError(withdrawalsResult.error!);
        return;
      }

      final profitAfterResult = getProfitAfterWithdrawalsUseCase.execute(
        netProfit: netProfitResult.data!,
        totalWithdrawals: withdrawalsResult.data!,
      );
      if (!profitAfterResult.isSuccess) {
        _emitError(profitAfterResult.error!);
        return;
      }

      final breakdownResult = await getExpenseBreakdownUseCase.execute(
        start: start,
        end: end,
      );
      if (!breakdownResult.isSuccess) {
        _emitError(breakdownResult.error!);
        return;
      }

      final transactionsResult = await getRecentTransactionsUseCase.execute();
      if (!transactionsResult.isSuccess) {
        _emitError(transactionsResult.error!);
        return;
      }

      final locations = await locationsFuture;
      final expenseTypes = await expenseTypesFuture;
      final locationNames = {
        for (final location in locations) location.id: location.name,
      };
      final expenseTypeNames = {
        for (final type in expenseTypes) type.id: type.name,
      };

      final transactionViewModels = transactionsResult.data!
          .map(
            (transaction) => DashboardTransactionViewData(
              id: transaction.id,
              type: transaction.type,
              amount: transaction.amount,
              date: transaction.date,
              locationName:
                  locationNames[transaction.locationId] ?? 'Unknown location',
              contextLabel: _contextLabelFor(transaction, expenseTypeNames),
              description: transaction.description,
            ),
          )
          .toList(growable: false);

      state = state.copyWith(
        isLoading: false,
        summary: DashboardSummaryData(
          totalSales: salesResult.data!,
          totalExpenses: expensesResult.data!,
          netProfit: netProfitResult.data!,
          totalWithdrawals: withdrawalsResult.data!,
          profitAfterWithdrawals: profitAfterResult.data!,
        ),
        expenseBreakdown: breakdownResult.data!,
        transactions: transactionViewModels,
        locationNames: locationNames,
        expenseTypeNames: expenseTypeNames,
        clearError: true,
      );
    } catch (_) {
      _emitError('Failed to load dashboard data. Please try again.');
    }
  }

  Future<void> applyQuickRange(DashboardQuickRange quickRange) async {
    if (quickRange == DashboardQuickRange.custom) {
      return;
    }
    final now = DateTime.now();
    state = state.copyWith(
      quickRange: quickRange,
      range: _rangeForPreset(quickRange, now),
    );
    await refresh();
  }

  Future<void> setCustomRange(DateTimeRange range) async {
    state = state.copyWith(
      range: range,
      quickRange: DashboardQuickRange.custom,
    );
    await refresh();
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void _emitError(String message) {
    state = state.copyWith(
      isLoading: false,
      errorMessage: message,
    );
  }
}

final dashboardControllerProvider =
    StateNotifierProvider<DashboardController, DashboardState>((ref) {
      final controller = DashboardController(
        getTotalSalesForPeriodUseCase: ref.watch(
          getTotalSalesForPeriodUseCaseProvider,
        ),
        getTotalExpensesForPeriodUseCase: ref.watch(
          getTotalExpensesForPeriodUseCaseProvider,
        ),
        getTotalWithdrawalsForPeriodUseCase: ref.watch(
          getTotalWithdrawalsForPeriodUseCaseProvider,
        ),
        getNetProfitForPeriodUseCase: ref.watch(
          getNetProfitForPeriodUseCaseProvider,
        ),
        getProfitAfterWithdrawalsUseCase: ref.watch(
          getProfitAfterWithdrawalsUseCaseProvider,
        ),
        getExpenseBreakdownUseCase: ref.watch(
          getExpenseBreakdownUseCaseProvider,
        ),
        getRecentTransactionsUseCase: ref.watch(
          getRecentTransactionsUseCaseProvider,
        ),
        locationRepository: ref.watch(locationRepositoryProvider),
        expenseTypeRepository: ref.watch(expenseTypeRepositoryProvider),
      );
      Future.microtask(controller.ensureLoaded);
      return controller;
    });

DateTimeRange _initialRange() => _rangeForPreset(
      DashboardQuickRange.month,
      DateTime.now(),
    );

DateTimeRange _rangeForPreset(DashboardQuickRange quickRange, DateTime now) {
  final todayStart = _startOfDay(now);
  final todayEnd = _endOfDay(now);
  switch (quickRange) {
    case DashboardQuickRange.today:
      return DateTimeRange(start: todayStart, end: todayEnd);
    case DashboardQuickRange.week:
      final start = _startOfDay(now.subtract(const Duration(days: 6)));
      return DateTimeRange(start: start, end: todayEnd);
    case DashboardQuickRange.month:
      final start = DateTime(now.year, now.month, 1);
      final end = _lastDayOfMonth(now.year, now.month);
      return DateTimeRange(start: start, end: end);
    case DashboardQuickRange.quarter:
      final quarterIndex = (now.month - 1) ~/ 3;
      final firstMonth = quarterIndex * 3 + 1;
      final start = DateTime(now.year, firstMonth, 1);
      final end = _lastDayOfMonth(now.year, firstMonth + 2);
      return DateTimeRange(start: start, end: end);
    case DashboardQuickRange.year:
      final start = DateTime(now.year, 1, 1);
      final end = DateTime(now.year, 12, 31, 23, 59, 59, 999);
      return DateTimeRange(start: start, end: end);
    case DashboardQuickRange.custom:
      return DateTimeRange(start: todayStart, end: todayEnd);
  }
}

DateTime _lastDayOfMonth(int year, int month) {
  final firstDayNextMonth = month >= 12
      ? DateTime(year + 1, 1, 1)
      : DateTime(year, month + 1, 1);
  final lastDay = firstDayNextMonth.subtract(const Duration(milliseconds: 1));
  return lastDay;
}

DateTime _startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _endOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

String _contextLabelFor(
  DashboardTransaction transaction,
  Map<String, String> expenseTypeNames,
) {
  if (transaction.type == DashboardTransactionType.sale) {
    return 'Sale';
  }
  final typeId = transaction.categoryOrTypeId;
  if (typeId == null) {
    return 'Expense';
  }
  return expenseTypeNames[typeId] ?? 'Expense';
}

