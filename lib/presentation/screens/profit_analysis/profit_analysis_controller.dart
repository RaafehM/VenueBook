import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/providers/profit_providers.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';

class ProfitAnalysisState {
  const ProfitAnalysisState({
    required this.range,
    required this.quickRange,
    required this.isLoading,
    required this.summary,
    required this.locations,
    required this.ownerShares,
    required this.chartEntries,
    required this.undistributedProfit,
    this.errorMessage,
  });

  factory ProfitAnalysisState.initial() {
    final now = DateTime.now();
    final currentMonthRange = _rangeForPreset(
      ProfitAnalysisQuickRange.month,
      now,
    );
    return ProfitAnalysisState(
      range: currentMonthRange,
      quickRange: ProfitAnalysisQuickRange.month,
      isLoading: false,
      summary: ProfitAnalysisSummary.zero(),
      locations: const [],
      ownerShares: const [],
      chartEntries: const [],
      undistributedProfit: 0,
    );
  }

  final DateTimeRange range;
  final ProfitAnalysisQuickRange quickRange;
  final bool isLoading;
  final ProfitAnalysisSummary summary;
  final List<ProfitAnalysisLocationRow> locations;
  final List<OwnerNetShareRow> ownerShares;
  final List<OwnerShareStackedBarEntry> chartEntries;
  final double undistributedProfit;
  final String? errorMessage;

  bool get hasData =>
      locations.isNotEmpty || summary.grossProfit.abs() > _epsilon;

  ProfitAnalysisState copyWith({
    DateTimeRange? range,
    ProfitAnalysisQuickRange? quickRange,
    bool? isLoading,
    ProfitAnalysisSummary? summary,
    List<ProfitAnalysisLocationRow>? locations,
    List<OwnerNetShareRow>? ownerShares,
    List<OwnerShareStackedBarEntry>? chartEntries,
    double? undistributedProfit,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProfitAnalysisState(
      range: range ?? this.range,
      quickRange: quickRange ?? this.quickRange,
      isLoading: isLoading ?? this.isLoading,
      summary: summary ?? this.summary,
      locations: locations ?? this.locations,
      ownerShares: ownerShares ?? this.ownerShares,
      chartEntries: chartEntries ?? this.chartEntries,
      undistributedProfit: undistributedProfit ?? this.undistributedProfit,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ProfitAnalysisSummary {
  const ProfitAnalysisSummary({
    required this.totalSales,
    required this.totalExpenses,
    required this.grossProfit,
    required this.totalWithdrawals,
    required this.netProfit,
  });

  factory ProfitAnalysisSummary.zero() => const ProfitAnalysisSummary(
    totalSales: 0,
    totalExpenses: 0,
    grossProfit: 0,
    totalWithdrawals: 0,
    netProfit: 0,
  );

  final double totalSales;
  final double totalExpenses;
  final double grossProfit;
  final double totalWithdrawals;
  final double netProfit;
}

class ProfitAnalysisLocationRow {
  const ProfitAnalysisLocationRow({
    required this.locationName,
    required this.totalSales,
    required this.totalExpenses,
    required this.netProfit,
    required this.distributableProfit,
    required this.ownerAllocations,
  });

  final String locationName;
  final double totalSales;
  final double totalExpenses;
  final double netProfit;
  final double distributableProfit;
  final List<OwnerAllocationRow> ownerAllocations;
}

class OwnerAllocationRow {
  const OwnerAllocationRow({
    required this.ownerName,
    required this.percentage,
    required this.amount,
  });

  final String ownerName;
  final double percentage;
  final double amount;
}

class OwnerNetShareRow {
  const OwnerNetShareRow({
    required this.ownerName,
    required this.amount,
    required this.percentageOfNet,
  });

  final String ownerName;
  final double amount;
  final double percentageOfNet;
}

class OwnerShareStackedBarEntry {
  const OwnerShareStackedBarEntry({
    required this.locationName,
    required this.segments,
  });

  final String locationName;
  final List<OwnerShareStackSegment> segments;

  double get total =>
      segments.fold<double>(0, (sum, segment) => sum + segment.amount);
}

class OwnerShareStackSegment {
  const OwnerShareStackSegment({required this.ownerName, required this.amount});

  final String ownerName;
  final double amount;
}

enum ProfitAnalysisQuickRange { today, week, month, quarter, year, custom }

class ProfitAnalysisController extends StateNotifier<ProfitAnalysisState> {
  ProfitAnalysisController({required this.profitCalculatorService})
    : super(ProfitAnalysisState.initial());

  final ProfitCalculatorService profitCalculatorService;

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
    final start = state.range.start;
    final end = state.range.end;
    state = state.copyWith(isLoading: true, clearError: true);

    final result = await profitCalculatorService.calculate(
      start: start,
      end: end,
    );
    if (!result.isSuccess) {
      _emitError(result.error ?? 'Unable to load profit analysis data.');
      _refreshInProgress = false;
      return;
    }

    final report = result.data!;
    final summary = ProfitAnalysisSummary(
      totalSales: report.totalSales,
      totalExpenses: report.totalExpenses,
      grossProfit: report.periodProfit,
      totalWithdrawals: report.totalWithdrawals,
      netProfit: report.profitAfterWithdrawals,
    );
    final locations = _buildLocationRows(report.locationBreakdowns);
    final ownerShares = _buildOwnerRows(
      report.ownerProfits,
      report.profitAfterWithdrawals,
    );
    final chartEntries = _buildStackedBarEntries(report.locationBreakdowns);

    state = state.copyWith(
      isLoading: false,
      summary: summary,
      locations: locations,
      ownerShares: ownerShares,
      chartEntries: chartEntries,
      undistributedProfit: report.undistributedProfit,
      clearError: true,
    );
    _refreshInProgress = false;
  }

  Future<void> applyQuickRange(
    ProfitAnalysisQuickRange quickRange, {
    DateTime? currentDate,
  }) async {
    if (quickRange == ProfitAnalysisQuickRange.custom) {
      return;
    }
    final now = currentDate ?? DateTime.now();
    state = state.copyWith(
      quickRange: quickRange,
      range: _rangeForPreset(quickRange, now),
    );
    await refresh();
  }

  Future<void> setCustomRange(DateTimeRange range) async {
    state = state.copyWith(
      range: range,
      quickRange: ProfitAnalysisQuickRange.custom,
    );
    await refresh();
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void _emitError(String message) {
    state = state.copyWith(isLoading: false, errorMessage: message);
  }
}

List<ProfitAnalysisLocationRow> _buildLocationRows(
  List<LocationProfitBreakdown> breakdowns,
) {
  return breakdowns
      .map(
        (breakdown) => ProfitAnalysisLocationRow(
          locationName: breakdown.locationName,
          totalSales: breakdown.totalSales,
          totalExpenses: breakdown.totalExpenses,
          netProfit: breakdown.netProfit,
          distributableProfit: breakdown.adjustedProfit,
          ownerAllocations: breakdown.ownerAllocations
              .map(
                (allocation) => OwnerAllocationRow(
                  ownerName: allocation.ownerName,
                  percentage: allocation.percentage,
                  amount: allocation.amount,
                ),
              )
              .toList(growable: false),
        ),
      )
      .toList(growable: false);
}

List<OwnerNetShareRow> _buildOwnerRows(
  List<OwnerProfitShare> ownerProfits,
  double netProfit,
) {
  final denominator = netProfit.abs() <= _epsilon ? null : netProfit;
  return ownerProfits
      .map(
        (entry) => OwnerNetShareRow(
          ownerName: entry.ownerName,
          amount: entry.amount,
          percentageOfNet: denominator == null
              ? 0
              : (entry.amount / denominator) * 100,
        ),
      )
      .toList(growable: false);
}

List<OwnerShareStackedBarEntry> _buildStackedBarEntries(
  List<LocationProfitBreakdown> breakdowns,
) {
  return breakdowns
      .map(
        (breakdown) => OwnerShareStackedBarEntry(
          locationName: breakdown.locationName,
          segments: breakdown.ownerAllocations
              .map(
                (allocation) => OwnerShareStackSegment(
                  ownerName: allocation.ownerName,
                  amount: allocation.amount,
                ),
              )
              .toList(growable: false),
        ),
      )
      .toList(growable: false);
}

DateTimeRange _initialRange() =>
    _rangeForPreset(ProfitAnalysisQuickRange.month, DateTime.now());

DateTimeRange _rangeForPreset(
  ProfitAnalysisQuickRange quickRange,
  DateTime now,
) {
  final todayStart = _startOfDay(now);
  final todayEnd = _endOfDay(now);
  switch (quickRange) {
    case ProfitAnalysisQuickRange.today:
      return DateTimeRange(start: todayStart, end: todayEnd);
    case ProfitAnalysisQuickRange.week:
      final start = _startOfDay(now.subtract(const Duration(days: 6)));
      return DateTimeRange(start: start, end: todayEnd);
    case ProfitAnalysisQuickRange.month:
      final start = DateTime(now.year, now.month, 1);
      final end = _lastDayOfMonth(now.year, now.month);
      return DateTimeRange(start: start, end: end);
    case ProfitAnalysisQuickRange.quarter:
      final quarterIndex = (now.month - 1) ~/ 3;
      final firstMonth = quarterIndex * 3 + 1;
      final start = DateTime(now.year, firstMonth, 1);
      final end = _lastDayOfMonth(now.year, firstMonth + 2);
      return DateTimeRange(start: start, end: end);
    case ProfitAnalysisQuickRange.year:
      final start = DateTime(now.year, 1, 1);
      final end = DateTime(now.year, 12, 31, 23, 59, 59, 999);
      return DateTimeRange(start: start, end: end);
    case ProfitAnalysisQuickRange.custom:
      return DateTimeRange(start: todayStart, end: todayEnd);
  }
}

DateTime _startOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime _endOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

DateTime _lastDayOfMonth(int year, int month) {
  final firstDayNextMonth = month >= 12
      ? DateTime(year + 1, 1, 1)
      : DateTime(year, month + 1, 1);
  return firstDayNextMonth.subtract(const Duration(milliseconds: 1));
}

const double _epsilon = 0.0001;

final profitAnalysisControllerProvider =
    StateNotifierProvider<ProfitAnalysisController, ProfitAnalysisState>((ref) {
      final controller = ProfitAnalysisController(
        profitCalculatorService: ref.watch(profitCalculatorServiceProvider),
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
      return controller;
    });
