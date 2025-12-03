import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/use_cases/expense/expense_breakdown_report_use_case.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

class ExpenseBreakdownState {
  const ExpenseBreakdownState({
    required this.isLoading,
    required this.groups,
    required this.totalAmount,
    required this.locationNames,
    required this.expenseTypeNames,
    this.errorMessage,
    this.filterStart,
    this.filterEnd,
    this.locationId,
    this.expenseTypeId,
  });

  factory ExpenseBreakdownState.initial() {
    final now = DateTime.now();
    return ExpenseBreakdownState(
      isLoading: false,
      groups: const [],
      totalAmount: 0,
      locationNames: const {},
      expenseTypeNames: const {},
      filterStart: rangeStartUtc(startOfCurrentMonth(now)),
      filterEnd: rangeEndUtc(endOfCurrentMonth(now)),
    );
  }

  final bool isLoading;
  final List<ExpenseBreakdownGroup> groups;
  final double totalAmount;
  final Map<String, String> locationNames;
  final Map<String, String> expenseTypeNames;
  final String? errorMessage;
  final DateTime? filterStart;
  final DateTime? filterEnd;
  final String? locationId;
  final String? expenseTypeId;

  ExpenseBreakdownState copyWith({
    bool? isLoading,
    List<ExpenseBreakdownGroup>? groups,
    double? totalAmount,
    Map<String, String>? locationNames,
    Map<String, String>? expenseTypeNames,
    String? errorMessage,
    bool clearError = false,
    DateTime? filterStart,
    DateTime? filterEnd,
    String? locationId,
    String? expenseTypeId,
  }) {
    return ExpenseBreakdownState(
      isLoading: isLoading ?? this.isLoading,
      groups: groups ?? this.groups,
      totalAmount: totalAmount ?? this.totalAmount,
      locationNames: locationNames ?? this.locationNames,
      expenseTypeNames: expenseTypeNames ?? this.expenseTypeNames,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      filterStart: filterStart ?? this.filterStart,
      filterEnd: filterEnd ?? this.filterEnd,
      locationId: locationId ?? this.locationId,
      expenseTypeId: expenseTypeId ?? this.expenseTypeId,
    );
  }
}

class ExpenseBreakdownController extends StateNotifier<ExpenseBreakdownState> {
  ExpenseBreakdownController({
    required this.getExpenseBreakdownReportUseCase,
    required this.locationRepository,
    required this.expenseTypeRepository,
  }) : super(ExpenseBreakdownState.initial());

  final GetExpenseBreakdownReportUseCase getExpenseBreakdownReportUseCase;
  final LocationRepository locationRepository;
  final ExpenseTypeRepository expenseTypeRepository;

  bool _loaded = false;
  bool _refreshInProgress = false;

  Future<void> ensureLoaded() async {
    if (_loaded) {
      return;
    }
    await refresh();
    _loaded = true;
  }

  Future<void> refresh() async {
    if (_refreshInProgress) {
      return;
    }
    _refreshInProgress = true;
    final start = state.filterStart ?? rangeStartUtc(DateTime.now());
    final end = state.filterEnd ?? rangeEndUtc(DateTime.now());
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final breakdownResult = await getExpenseBreakdownReportUseCase.execute(
        start: start,
        end: end,
        locationId: state.locationId,
        expenseTypeId: state.expenseTypeId,
      );
      if (!breakdownResult.isSuccess) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: breakdownResult.error,
        );
        return;
      }

      final locationsFuture = locationRepository.fetchLocations(
        includeInactive: true,
      );
      final typesFuture = expenseTypeRepository.fetchTypes(
        includeInactive: true,
      );

      final report = breakdownResult.data!;
      final locations = await locationsFuture;
      final types = await typesFuture;

      final locationNames = {
        for (final location in locations) location.id: location.name,
      };
      final expenseTypeNames = {for (final type in types) type.id: type.name};

      state = state.copyWith(
        isLoading: false,
        groups: report.groups,
        totalAmount: report.totalAmount,
        locationNames: locationNames,
        expenseTypeNames: expenseTypeNames,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load expense breakdown. Please try again.',
      );
    } finally {
      _refreshInProgress = false;
    }
  }

  Future<void> applyDateRange(DateTimeRange range) async {
    state = state.copyWith(
      filterStart: rangeStartUtc(range.start),
      filterEnd: rangeEndUtc(range.end),
    );
    await refresh();
  }

  Future<void> setLocationFilter(String? locationId) async {
    state = state.copyWith(locationId: _normalizeFilter(locationId));
    await refresh();
  }

  Future<void> setExpenseTypeFilter(String? expenseTypeId) async {
    state = state.copyWith(expenseTypeId: _normalizeFilter(expenseTypeId));
    await refresh();
  }

  void resetFilters() {
    state = ExpenseBreakdownState.initial();
    Future.microtask(refresh);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  String? _normalizeFilter(String? value) {
    if (value == null) {
      return null;
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}

final expenseBreakdownControllerProvider =
    StateNotifierProvider<ExpenseBreakdownController, ExpenseBreakdownState>((
      ref,
    ) {
      final controller = ExpenseBreakdownController(
        getExpenseBreakdownReportUseCase: ref.watch(
          getExpenseBreakdownReportUseCaseProvider,
        ),
        locationRepository: ref.watch(locationRepositoryProvider),
        expenseTypeRepository: ref.watch(expenseTypeRepositoryProvider),
      );
      Future.microtask(controller.ensureLoaded);
      ref.listen<DataRefreshEvent?>(dataRefreshProvider, (_, event) {
        if (event == null || !controller.mounted) {
          return;
        }
        if (event.topic == DataRefreshTopic.expenses) {
          controller.refresh();
        }
      });
      return controller;
    });
