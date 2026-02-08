/// Utility functions for calendar-based period calculations.
///
/// These functions calculate periods based on calendar boundaries
/// (e.g., Monday-Sunday for week, first-last day of month) rather than
/// rolling periods (e.g., last 7 days from today).
library;

/// Returns the start of the current week (Monday at 00:00:00).
///
/// The week starts on Monday and ends on Sunday.
DateTime startOfCurrentWeek(DateTime now) {
  final weekday = now.weekday;
  // Monday is 1, so we subtract (weekday - 1) days to get to Monday
  final daysFromMonday = weekday - 1;
  final monday = DateTime(now.year, now.month, now.day)
      .subtract(Duration(days: daysFromMonday));
  return monday;
}

/// Returns the end of the current week (Sunday at 23:59:59.999).
///
/// The week starts on Monday and ends on Sunday.
DateTime endOfCurrentWeek(DateTime now) {
  final weekday = now.weekday;
  // Sunday is 7, so we add (7 - weekday) days to get to Sunday
  final daysToSunday = 7 - weekday;
  final sunday = DateTime(now.year, now.month, now.day)
      .add(Duration(days: daysToSunday));
  return DateTime(
    sunday.year,
    sunday.month,
    sunday.day,
    23,
    59,
    59,
    999,
  );
}

/// Returns the start of the current month (first day at 00:00:00).
DateTime startOfCurrentMonth(DateTime now) {
  return DateTime(now.year, now.month, 1);
}

/// Returns the end of the current month (last day at 23:59:59.999).
DateTime endOfCurrentMonth(DateTime now) {
  final lastDay = _lastDayOfMonth(now.year, now.month);
  return DateTime(
    lastDay.year,
    lastDay.month,
    lastDay.day,
    23,
    59,
    59,
    999,
  );
}

/// Returns the start of the current quarter (first day of quarter at 00:00:00).
///
/// Quarters are:
/// - Q1: January-March
/// - Q2: April-June
/// - Q3: July-September
/// - Q4: October-December
DateTime startOfCurrentQuarter(DateTime now) {
  final quarterIndex = (now.month - 1) ~/ 3;
  final firstMonth = quarterIndex * 3 + 1;
  return DateTime(now.year, firstMonth, 1);
}

/// Returns the end of the current quarter (last day of quarter at 23:59:59.999).
///
/// Quarters are:
/// - Q1: January-March
/// - Q2: April-June
/// - Q3: July-September
/// - Q4: October-December
DateTime endOfCurrentQuarter(DateTime now) {
  final quarterIndex = (now.month - 1) ~/ 3;
  final lastMonth = quarterIndex * 3 + 3;
  final lastDay = _lastDayOfMonth(now.year, lastMonth);
  return DateTime(
    lastDay.year,
    lastDay.month,
    lastDay.day,
    23,
    59,
    59,
    999,
  );
}

/// Returns the start of the current year (January 1 at 00:00:00).
DateTime startOfCurrentYear(DateTime now) {
  return DateTime(now.year, 1, 1);
}

/// Returns the end of the current year (December 31 at 23:59:59.999).
DateTime endOfCurrentYear(DateTime now) {
  return DateTime(now.year, 12, 31, 23, 59, 59, 999);
}

/// Returns the last day of the given month.
DateTime _lastDayOfMonth(int year, int month) {
  final firstDayNextMonth = month >= 12
      ? DateTime(year + 1, 1, 1)
      : DateTime(year, month + 1, 1);
  return firstDayNextMonth.subtract(const Duration(milliseconds: 1));
}

