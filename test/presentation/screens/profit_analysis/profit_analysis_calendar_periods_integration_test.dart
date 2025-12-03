import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/presentation/screens/profit_analysis/profit_analysis_controller.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

void main() {
  group('Profit Analysis Calendar Periods Integration', () {
    test('week preset uses calendar week (Monday to Sunday)', () {
      // Wednesday, May 15, 2025
      final wednesday = DateTime(2025, 5, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.week, wednesday);

      // Week should start on Monday, May 12 and end on Sunday, May 18
      expect(range.start, startOfCurrentWeek(wednesday));
      expect(range.end, endOfCurrentWeek(wednesday));
      expect(range.start, DateTime(2025, 5, 12));
      expect(range.end, DateTime(2025, 5, 18, 23, 59, 59, 999));
    });

    test('week preset handles Sunday correctly', () {
      // Sunday, May 18, 2025
      final sunday = DateTime(2025, 5, 18);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.week, sunday);

      // Week should start on Monday, May 12 and end on Sunday, May 18
      expect(range.start, startOfCurrentWeek(sunday));
      expect(range.end, endOfCurrentWeek(sunday));
      expect(range.start, DateTime(2025, 5, 12));
      expect(range.end, DateTime(2025, 5, 18, 23, 59, 59, 999));
    });

    test('week preset handles Monday correctly', () {
      // Monday, May 12, 2025
      final monday = DateTime(2025, 5, 12);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.week, monday);

      // Week should start and end on the same week boundaries
      expect(range.start, startOfCurrentWeek(monday));
      expect(range.end, endOfCurrentWeek(monday));
      expect(range.start, DateTime(2025, 5, 12));
      expect(range.end, DateTime(2025, 5, 18, 23, 59, 59, 999));
    });

    test('month preset uses calendar month (first to last day)', () {
      // May 15, 2025
      final date = DateTime(2025, 5, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.month, date);

      expect(range.start, startOfCurrentMonth(date));
      expect(range.end, endOfCurrentMonth(date));
      expect(range.start, DateTime(2025, 5, 1));
      expect(range.end, DateTime(2025, 5, 31, 23, 59, 59, 999));
    });

    test('month preset handles February correctly', () {
      // February 15, 2025 (non-leap year)
      final date = DateTime(2025, 2, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.month, date);

      expect(range.start, startOfCurrentMonth(date));
      expect(range.end, endOfCurrentMonth(date));
      expect(range.start, DateTime(2025, 2, 1));
      expect(range.end, DateTime(2025, 2, 28, 23, 59, 59, 999));
    });

    test('month preset handles February in leap year correctly', () {
      // February 15, 2024 (leap year)
      final date = DateTime(2024, 2, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.month, date);

      expect(range.start, startOfCurrentMonth(date));
      expect(range.end, endOfCurrentMonth(date));
      expect(range.start, DateTime(2024, 2, 1));
      expect(range.end, DateTime(2024, 2, 29, 23, 59, 59, 999));
    });

    test('quarter preset uses calendar quarter', () {
      // May 15, 2025 (Q2)
      final date = DateTime(2025, 5, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.quarter, date);

      expect(range.start, startOfCurrentQuarter(date));
      expect(range.end, endOfCurrentQuarter(date));
      expect(range.start, DateTime(2025, 4, 1));
      expect(range.end, DateTime(2025, 6, 30, 23, 59, 59, 999));
    });

    test('quarter preset handles Q1 correctly', () {
      // February 15, 2025 (Q1)
      final date = DateTime(2025, 2, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.quarter, date);

      expect(range.start, startOfCurrentQuarter(date));
      expect(range.end, endOfCurrentQuarter(date));
      expect(range.start, DateTime(2025, 1, 1));
      expect(range.end, DateTime(2025, 3, 31, 23, 59, 59, 999));
    });

    test('quarter preset handles Q4 correctly', () {
      // November 15, 2025 (Q4)
      final date = DateTime(2025, 11, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.quarter, date);

      expect(range.start, startOfCurrentQuarter(date));
      expect(range.end, endOfCurrentQuarter(date));
      expect(range.start, DateTime(2025, 10, 1));
      expect(range.end, DateTime(2025, 12, 31, 23, 59, 59, 999));
    });

    test('year preset uses calendar year (January 1 to December 31)', () {
      // June 15, 2025
      final date = DateTime(2025, 6, 15);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.year, date);

      expect(range.start, startOfCurrentYear(date));
      expect(range.end, endOfCurrentYear(date));
      expect(range.start, DateTime(2025, 1, 1));
      expect(range.end, DateTime(2025, 12, 31, 23, 59, 59, 999));
    });

    test('year preset handles January 1 correctly', () {
      // January 1, 2025
      final date = DateTime(2025, 1, 1);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.year, date);

      expect(range.start, startOfCurrentYear(date));
      expect(range.end, endOfCurrentYear(date));
      expect(range.start, DateTime(2025, 1, 1));
      expect(range.end, DateTime(2025, 12, 31, 23, 59, 59, 999));
    });

    test('year preset handles December 31 correctly', () {
      // December 31, 2025
      final date = DateTime(2025, 12, 31);
      final range = _rangeForPreset(ProfitAnalysisQuickRange.year, date);

      expect(range.start, startOfCurrentYear(date));
      expect(range.end, endOfCurrentYear(date));
      expect(range.start, DateTime(2025, 1, 1));
      expect(range.end, DateTime(2025, 12, 31, 23, 59, 59, 999));
    });
  });
}

// Helper function that mirrors the private _rangeForPreset in profit_analysis_controller.dart
DateTimeRange _rangeForPreset(
  ProfitAnalysisQuickRange quickRange,
  DateTime now,
) {
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
  switch (quickRange) {
    case ProfitAnalysisQuickRange.today:
      return DateTimeRange(start: todayStart, end: todayEnd);
    case ProfitAnalysisQuickRange.week:
      final start = startOfCurrentWeek(now);
      final end = endOfCurrentWeek(now);
      return DateTimeRange(start: start, end: end);
    case ProfitAnalysisQuickRange.month:
      final start = startOfCurrentMonth(now);
      final end = endOfCurrentMonth(now);
      return DateTimeRange(start: start, end: end);
    case ProfitAnalysisQuickRange.quarter:
      final start = startOfCurrentQuarter(now);
      final end = endOfCurrentQuarter(now);
      return DateTimeRange(start: start, end: end);
    case ProfitAnalysisQuickRange.year:
      final start = startOfCurrentYear(now);
      final end = endOfCurrentYear(now);
      return DateTimeRange(start: start, end: end);
    case ProfitAnalysisQuickRange.custom:
      return DateTimeRange(start: todayStart, end: todayEnd);
  }
}

