import 'package:flutter/material.dart';

/// Shared chip that exposes a compact date range selector using Flutter's
/// built-in [showDateRangePicker].
///
/// Requirements reference:
/// - `docs/hub/development/phase-1-mvp.md#6-date-range-filtering`
class DateRangeFilterChip extends StatelessWidget {
  const DateRangeFilterChip({
    super.key,
    required this.range,
    required this.onRangeChanged,
    this.label = 'Date range',
    this.firstDate,
    this.lastDate,
  });

  /// Current value shown to the user. The [DateTime] values are expected to be
  /// in the local timezone for accurate formatting.
  final DateTimeRange range;

  /// Callback invoked when the user picks a new range from the date range picker.
  final Future<void> Function(DateTimeRange range) onRangeChanged;

  final String label;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.date_range, size: 18),
      label: Text('$label: ${_formatRange(context)}'),
      onPressed: () async {
        final picked = await showDateRangePicker(
          context: context,
          initialDateRange: range,
          firstDate: firstDate ?? DateTime(range.start.year - 5, 1, 1),
          lastDate: lastDate ?? DateTime.now(),
        );
        if (picked != null) {
          await onRangeChanged(picked);
        }
      },
    );
  }

  String _formatRange(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final startLabel = localizations.formatCompactDate(range.start);
    final endLabel = localizations.formatCompactDate(range.end);
    if (startLabel == endLabel) {
      return startLabel;
    }
    return '$startLabel – $endLabel';
  }
}

/// Normalizes a [DateTime] to the start of the day in UTC.
DateTime rangeStartUtc(DateTime date) {
  final localStart = DateTime(date.year, date.month, date.day);
  return localStart.toUtc();
}

/// Normalizes a [DateTime] to the end of the day in UTC.
DateTime rangeEndUtc(DateTime date) {
  final localEnd = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
  return localEnd.toUtc();
}

/// Builds a local [DateTimeRange] suitable for feeding into the filter chip
/// based on stored UTC timestamps.
DateTimeRange resolveLocalRange(
  DateTime? startUtc,
  DateTime? endUtc, {
  int fallbackDays = 7,
}) {
  final now = DateTime.now().toUtc();
  final resolvedEnd = (endUtc ?? now).toUtc();
  final tentativeStart =
      (startUtc ?? resolvedEnd.subtract(Duration(days: fallbackDays))).toUtc();
  final normalizedStart = tentativeStart.isAfter(resolvedEnd)
      ? resolvedEnd
      : tentativeStart;
  return DateTimeRange(
    start: normalizedStart.toLocal(),
    end: resolvedEnd.toLocal(),
  );
}
