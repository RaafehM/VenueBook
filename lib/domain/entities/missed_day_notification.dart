/// Domain entity describing a single missed day notification entry.
///
/// References:
/// - `docs/hub/development/phase-1-mvp.md#9-in-app-missed-day-notifications`
/// - `docs/hub/overview/tech_specs.md#58-in-app-notifications`
class MissedDayNotification {
  MissedDayNotification({
    required this.id,
    required DateTime missedDate,
    required this.missingSales,
    required this.missingExpenses,
    required DateTime createdAt,
    this.isDismissed = false,
    DateTime? dismissedAt,
  }) : missedDate = _normalizeDate(missedDate),
       createdAt = createdAt.toUtc(),
       dismissedAt = dismissedAt?.toUtc() {
    _validateId(id);
    _validateDate(this.missedDate);
    _validateFlags(missingSales, missingExpenses);
    _validateDismissState(this.isDismissed, this.dismissedAt);
  }

  final String id;
  final DateTime missedDate;
  final bool missingSales;
  final bool missingExpenses;
  final bool isDismissed;
  final DateTime? dismissedAt;
  final DateTime createdAt;

  /// Whether both sales and expenses were missing for the day.
  bool get missingBoth => missingSales && missingExpenses;

  MissedDayNotification copyWith({
    bool? missingSales,
    bool? missingExpenses,
    bool? isDismissed,
    DateTime? dismissedAt,
  }) {
    final nextMissingSales = missingSales ?? this.missingSales;
    final nextMissingExpenses = missingExpenses ?? this.missingExpenses;
    final nextIsDismissed = isDismissed ?? this.isDismissed;
    final nextDismissedAt = nextIsDismissed
        ? dismissedAt ?? this.dismissedAt
        : null;

    return MissedDayNotification(
      id: id,
      missedDate: missedDate,
      missingSales: nextMissingSales,
      missingExpenses: nextMissingExpenses,
      createdAt: createdAt,
      isDismissed: nextIsDismissed,
      dismissedAt: nextDismissedAt,
    );
  }

  static DateTime _normalizeDate(DateTime value) {
    final utc = value.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day);
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('MissedDayNotification.id cannot be empty');
    }
  }

  static void _validateDate(DateTime value) {
    final today = DateTime.now().toUtc();
    if (value.isAfter(today)) {
      throw ArgumentError('Missed day cannot be in the future.');
    }
  }

  static void _validateFlags(bool missingSales, bool missingExpenses) {
    if (!missingSales && !missingExpenses) {
      throw ArgumentError(
        'At least one of missingSales/missingExpenses must be true.',
      );
    }
  }

  static void _validateDismissState(bool isDismissed, DateTime? dismissedAt) {
    if (isDismissed && dismissedAt == null) {
      throw ArgumentError('Dismissed notifications require dismissedAt.');
    }
    if (!isDismissed && dismissedAt != null) {
      throw ArgumentError(
        'dismissedAt must be null when notification is not dismissed.',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MissedDayNotification && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
