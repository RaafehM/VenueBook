import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/missed_day_notification_settings.dart';

void main() {
  group('MissedDayNotificationSettings', () {
    test('persists history range when serialized', () {
      const settings = MissedDayNotificationSettings(historyRangeDays: 45);

      final restored =
          MissedDayNotificationSettings.fromStorage(settings.toStorage());

      expect(restored.historyRangeDays, 45);
      expect(restored.lookbackDays, settings.lookbackDays);
    });

    test('copyWith updates history range', () {
      const settings = MissedDayNotificationSettings(historyRangeDays: 15);
      final next = settings.copyWith(historyRangeDays: 20);

      expect(next.historyRangeDays, 20);
      expect(settings.historyRangeDays, 15);
    });
  });
}

