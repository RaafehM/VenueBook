import 'dart:convert';

/// Persisted preferences that control how missed day notifications behave.
///
/// References:
/// - docs/hub/overview/tech_specs.md#58-in-app-notifications
class MissedDayNotificationSettings {
  const MissedDayNotificationSettings({
    this.isEnabled = true,
    this.lookbackDays = defaultLookbackDays,
    this.requireSales = true,
    this.requireExpenses = true,
  }) : assert(
         lookbackDays >= minLookbackDays && lookbackDays <= maxLookbackDays,
         'Lookback must fall within supported range.',
       ),
       assert(
         requireSales || requireExpenses,
         'At least one entry type must be required.',
       );

  static const int minLookbackDays = 1;
  static const int maxLookbackDays = 90;
  static const int defaultLookbackDays = 5;

  factory MissedDayNotificationSettings.fromStorage(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic>) {
        return const MissedDayNotificationSettings();
      }
      return MissedDayNotificationSettings(
        isEnabled: decoded['enabled'] as bool? ?? true,
        lookbackDays: decoded['lookback_days'] as int? ?? defaultLookbackDays,
        requireSales: decoded['require_sales'] as bool? ?? true,
        requireExpenses: decoded['require_expenses'] as bool? ?? true,
      );
    } catch (_) {
      return const MissedDayNotificationSettings();
    }
  }

  final bool isEnabled;
  final int lookbackDays;
  final bool requireSales;
  final bool requireExpenses;

  MissedDayNotificationSettings copyWith({
    bool? isEnabled,
    int? lookbackDays,
    bool? requireSales,
    bool? requireExpenses,
  }) {
    return MissedDayNotificationSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      lookbackDays: lookbackDays ?? this.lookbackDays,
      requireSales: requireSales ?? this.requireSales,
      requireExpenses: requireExpenses ?? this.requireExpenses,
    );
  }

  String toStorage() {
    final payload = <String, dynamic>{
      'enabled': isEnabled,
      'lookback_days': lookbackDays,
      'require_sales': requireSales,
      'require_expenses': requireExpenses,
    };
    return jsonEncode(payload);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MissedDayNotificationSettings &&
            other.isEnabled == isEnabled &&
            other.lookbackDays == lookbackDays &&
            other.requireSales == requireSales &&
            other.requireExpenses == requireExpenses;
  }

  @override
  int get hashCode =>
      Object.hash(isEnabled, lookbackDays, requireSales, requireExpenses);
}
