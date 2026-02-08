import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/controllers/notification_settings_controller.dart';
import 'package:venuebook/domain/entities/missed_day_notification_settings.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';

void main() {
  group('NotificationSettingsController', () {
    late _InMemorySettingsRepository repository;
    late NotificationSettingsController controller;

    setUp(() {
      repository = _InMemorySettingsRepository();
      controller = NotificationSettingsController(
        settingsRepository: repository,
      );
    });

    Future<void> pumpController() async {
      await Future<void>.delayed(Duration.zero);
    }

    test('restores stored settings when available', () async {
      final stored = const MissedDayNotificationSettings(
        isEnabled: false,
        lookbackDays: 10,
        historyRangeDays: 25,
        requireSales: false,
        requireExpenses: true,
      );
      repository.seed(stored.toStorage());

      controller = NotificationSettingsController(
        settingsRepository: repository,
      );
      await pumpController();

      expect(controller.state.settings, stored);
      expect(controller.state.isLoading, isFalse);
    });

    test('validates lookback days before saving', () async {
      await pumpController();
      final failure = await controller.setLookbackDays(500);
      expect(failure.isSuccess, isFalse);
      expect(
        controller.state.settings.lookbackDays,
        MissedDayNotificationSettings.defaultLookbackDays,
      );

      final success = await controller.setLookbackDays(20);
      expect(success.isSuccess, isTrue);
      expect(controller.state.settings.lookbackDays, 20);
    });

    test('validates history range before saving', () async {
      await pumpController();
      final failure = await controller.setHistoryRangeDays(0);
      expect(failure.isSuccess, isFalse);
      expect(
        controller.state.settings.historyRangeDays,
        MissedDayNotificationSettings.defaultHistoryRangeDays,
      );

      final success = await controller.setHistoryRangeDays(45);
      expect(success.isSuccess, isTrue);
      expect(controller.state.settings.historyRangeDays, 45);
    });

    test('prevents disabling all entry type requirements', () async {
      await pumpController();
      final disableSales = await controller.setRequireSales(false);
      expect(disableSales.isSuccess, isTrue);
      expect(controller.state.settings.requireSales, isFalse);

      final disableExpenses = await controller.setRequireExpenses(false);
      expect(disableExpenses.isSuccess, isFalse);
      expect(controller.state.settings.requireExpenses, isTrue);
    });
  });
}

class _InMemorySettingsRepository implements AppSettingsRepository {
  final Map<String, String> _storage = {};

  void seed(String value) {
    _storage['missed_day_notification_settings'] = value;
  }

  @override
  Future<String?> read(String key) async => _storage[key];

  @override
  Future<void> upsert(String key, String value) async {
    _storage[key] = value;
  }
}
