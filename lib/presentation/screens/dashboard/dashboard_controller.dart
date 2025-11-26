import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/controllers/notification_settings_controller.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';
import 'package:venuebook/application/providers/dashboard_providers.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/profit_providers.dart';
import 'package:venuebook/application/providers/missed_day_notification_providers.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/application/providers/notification_settings_providers.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';
import 'package:venuebook/domain/entities/dashboard_metrics.dart';

class DashboardState {
  const DashboardState({
    required this.range,
    required this.quickRange,
    required this.isLoading,
    required this.summary,
    required this.profitReport,
    required this.expenseBreakdown,
    required this.transactions,
    required this.locationNames,
    required this.expenseTypeNames,
    required this.missedDayNotifications,
    required this.chartData,
    required this.selectedChart,
    this.highlightedTrendPoint,
    this.highlightedLocationEntry,
    this.highlightedExpenseSlice,
    this.highlightedSalesSlice,
    this.errorMessage,
  });

  factory DashboardState.initial() => DashboardState(
    range: _initialRange(),
    quickRange: DashboardQuickRange.month,
    isLoading: false,
    summary: DashboardSummaryData.zero(),
    profitReport: ProfitCalculationResult.empty(),
    expenseBreakdown: const [],
    transactions: const [],
    locationNames: const {},
    expenseTypeNames: const {},
    missedDayNotifications: const [],
    chartData: DashboardChartData.empty(),
    selectedChart: DashboardChartType.salesVsExpenses,
    highlightedTrendPoint: null,
    highlightedLocationEntry: null,
    highlightedExpenseSlice: null,
    highlightedSalesSlice: null,
  );

  final DateTimeRange range;
  final DashboardQuickRange quickRange;
  final bool isLoading;
  final DashboardSummaryData summary;
  final ProfitCalculationResult profitReport;
  final List<ExpenseBreakdownEntry> expenseBreakdown;
  final List<DashboardTransactionViewData> transactions;
  final Map<String, String> locationNames;
  final Map<String, String> expenseTypeNames;
  final List<MissedDayNotification> missedDayNotifications;
  final DashboardChartData chartData;
  final DashboardChartType selectedChart;
  final SalesExpenseTrendPoint? highlightedTrendPoint;
  final LocationProfitChartEntry? highlightedLocationEntry;
  final CategoryBreakdownSlice? highlightedExpenseSlice;
  final CategoryBreakdownSlice? highlightedSalesSlice;
  final String? errorMessage;

  DashboardState copyWith({
    DateTimeRange? range,
    DashboardQuickRange? quickRange,
    bool? isLoading,
    DashboardSummaryData? summary,
    ProfitCalculationResult? profitReport,
    List<ExpenseBreakdownEntry>? expenseBreakdown,
    List<DashboardTransactionViewData>? transactions,
    Map<String, String>? locationNames,
    Map<String, String>? expenseTypeNames,
    List<MissedDayNotification>? missedDayNotifications,
    DashboardChartData? chartData,
    DashboardChartType? selectedChart,
    SalesExpenseTrendPoint? highlightedTrendPoint,
    LocationProfitChartEntry? highlightedLocationEntry,
    CategoryBreakdownSlice? highlightedExpenseSlice,
    CategoryBreakdownSlice? highlightedSalesSlice,
    bool updateTrendPoint = false,
    bool updateLocationEntry = false,
    bool updateExpenseSlice = false,
    bool updateSalesSlice = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      range: range ?? this.range,
      quickRange: quickRange ?? this.quickRange,
      isLoading: isLoading ?? this.isLoading,
      summary: summary ?? this.summary,
      profitReport: profitReport ?? this.profitReport,
      expenseBreakdown: expenseBreakdown ?? this.expenseBreakdown,
      transactions: transactions ?? this.transactions,
      locationNames: locationNames ?? this.locationNames,
      expenseTypeNames: expenseTypeNames ?? this.expenseTypeNames,
      missedDayNotifications:
          missedDayNotifications ?? this.missedDayNotifications,
      chartData: chartData ?? this.chartData,
      selectedChart: selectedChart ?? this.selectedChart,
      highlightedTrendPoint: updateTrendPoint
          ? highlightedTrendPoint
          : this.highlightedTrendPoint,
      highlightedLocationEntry: updateLocationEntry
          ? highlightedLocationEntry
          : this.highlightedLocationEntry,
      highlightedExpenseSlice: updateExpenseSlice
          ? highlightedExpenseSlice
          : this.highlightedExpenseSlice,
      highlightedSalesSlice: updateSalesSlice
          ? highlightedSalesSlice
          : this.highlightedSalesSlice,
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

enum DashboardChartType {
  salesVsExpenses,
  profitByLocation,
  expenseBreakdown,
  salesBreakdown,
}

class DashboardController extends StateNotifier<DashboardState> {
  DashboardController({
    required this.ref,
    required this.profitCalculatorService,
    required this.getExpenseBreakdownUseCase,
    required this.getRecentTransactionsUseCase,
    required this.locationRepository,
    required this.expenseTypeRepository,
    required this.missedDayDetectionService,
    required this.missedDayNotificationRepository,
    required this.chartDataService,
  }) : super(DashboardState.initial());

  final StateNotifierProviderRef<DashboardController, DashboardState> ref;
  final ProfitCalculatorService profitCalculatorService;
  final GetExpenseBreakdownUseCase getExpenseBreakdownUseCase;
  final GetRecentTransactionsUseCase getRecentTransactionsUseCase;
  final LocationRepository locationRepository;
  final ExpenseTypeRepository expenseTypeRepository;
  final MissedDayDetectionService missedDayDetectionService;
  final MissedDayNotificationRepository missedDayNotificationRepository;
  final ChartDataService chartDataService;

  bool _initialized = false;
  bool _refreshInProgress = false;

  Future<void> ensureLoaded() async {
    if (_initialized) {
      return;
    }
    await refresh();
    _initialized = true;
  }

  Future<void> refresh() async {
    if (_refreshInProgress) {
      return;
    }
    _refreshInProgress = true;
    final selectedRange = state.range;
    final start = selectedRange.start;
    final end = selectedRange.end;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final notificationSettings = ref
          .read(notificationSettingsControllerProvider)
          .settings;
      final detectionResult = await missedDayDetectionService.run(
        settings: notificationSettings,
      );
      if (!detectionResult.isSuccess) {
        _emitError(detectionResult.error!);
        return;
      }
      final notifications = detectionResult.data!;
      state = state.copyWith(missedDayNotifications: notifications);

      final locationsFuture = locationRepository.fetchLocations(
        includeInactive: true,
      );
      final expenseTypesFuture = expenseTypeRepository.fetchTypes(
        includeInactive: true,
      );

      final profitResult = await profitCalculatorService.calculate(
        start: start,
        end: end,
      );
      if (!profitResult.isSuccess) {
        _emitError(profitResult.error!);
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

      final chartDataResult = await chartDataService.load(
        start: start,
        end: end,
      );
      if (!chartDataResult.isSuccess) {
        _emitError(chartDataResult.error!);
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
          totalSales: profitResult.data!.totalSales,
          totalExpenses: profitResult.data!.totalExpenses,
          netProfit: profitResult.data!.periodProfit,
          totalWithdrawals: profitResult.data!.totalWithdrawals,
          profitAfterWithdrawals: profitResult.data!.profitAfterWithdrawals,
        ),
        profitReport: profitResult.data!,
        expenseBreakdown: breakdownResult.data!,
        transactions: transactionViewModels,
        locationNames: locationNames,
        expenseTypeNames: expenseTypeNames,
        missedDayNotifications: notifications,
        chartData: chartDataResult.data!,
        highlightedTrendPoint: null,
        highlightedLocationEntry: null,
        highlightedExpenseSlice: null,
        highlightedSalesSlice: null,
        updateTrendPoint: true,
        updateLocationEntry: true,
        updateExpenseSlice: true,
        updateSalesSlice: true,
        clearError: true,
      );
    } catch (_) {
      _emitError('Failed to load dashboard data. Please try again.');
    } finally {
      _refreshInProgress = false;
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

  void selectChart(DashboardChartType chart) {
    if (state.selectedChart == chart) {
      return;
    }
    state = state.copyWith(selectedChart: chart);
  }

  void highlightTrendPoint(SalesExpenseTrendPoint? point) {
    state = state.copyWith(
      highlightedTrendPoint: point,
      updateTrendPoint: true,
    );
  }

  void highlightLocationEntry(LocationProfitChartEntry? entry) {
    state = state.copyWith(
      highlightedLocationEntry: entry,
      updateLocationEntry: true,
    );
  }

  void highlightExpenseSlice(CategoryBreakdownSlice? slice) {
    state = state.copyWith(
      highlightedExpenseSlice: slice,
      updateExpenseSlice: true,
    );
  }

  void highlightSalesSlice(CategoryBreakdownSlice? slice) {
    state = state.copyWith(
      highlightedSalesSlice: slice,
      updateSalesSlice: true,
    );
  }

  Future<void> dismissNotification(String id) async {
    try {
      await missedDayNotificationRepository.dismiss(id);
      await _reloadMissedDayNotifications();
    } catch (_) {
      _emitError('Failed to dismiss notification. Please try again.');
    }
  }

  Future<void> dismissAllNotifications() async {
    try {
      await missedDayNotificationRepository.dismissAll();
      await _reloadMissedDayNotifications();
    } catch (_) {
      _emitError('Failed to dismiss notifications. Please try again.');
    }
  }

  void _emitError(String message) {
    state = state.copyWith(isLoading: false, errorMessage: message);
  }

  Future<void> _reloadMissedDayNotifications() async {
    final notifications = await missedDayNotificationRepository.fetchActive();
    state = state.copyWith(missedDayNotifications: notifications);
  }
}

final dashboardControllerProvider =
    StateNotifierProvider<DashboardController, DashboardState>((ref) {
      final controller = DashboardController(
        ref: ref,
        profitCalculatorService: ref.watch(profitCalculatorServiceProvider),
        getExpenseBreakdownUseCase: ref.watch(
          getExpenseBreakdownUseCaseProvider,
        ),
        getRecentTransactionsUseCase: ref.watch(
          getRecentTransactionsUseCaseProvider,
        ),
        locationRepository: ref.watch(locationRepositoryProvider),
        expenseTypeRepository: ref.watch(expenseTypeRepositoryProvider),
        missedDayDetectionService: ref.watch(missedDayDetectionServiceProvider),
        missedDayNotificationRepository: ref.watch(
          missedDayNotificationRepositoryProvider,
        ),
        chartDataService: ref.watch(chartDataServiceProvider),
      );
      Future.microtask(controller.ensureLoaded);
      ref.listen<DataRefreshEvent?>(dataRefreshProvider, (_, event) {
        if (event == null || !controller.mounted) {
          return;
        }
        switch (event.topic) {
          case DataRefreshTopic.sales:
          case DataRefreshTopic.expenses:
          case DataRefreshTopic.withdrawals:
          case DataRefreshTopic.locations:
            controller.refresh();
            break;
          default:
            break;
        }
      });
      ref.listen<NotificationSettingsState>(
        notificationSettingsControllerProvider,
        (previous, next) {
          if (next.isLoading || !controller.mounted) {
            return;
          }
          final prevSettings = previous?.settings;
          if (prevSettings == next.settings) {
            return;
          }
          controller.refresh();
        },
      );
      return controller;
    });

DateTimeRange _initialRange() =>
    _rangeForPreset(DashboardQuickRange.month, DateTime.now());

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

DateTime _startOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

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
