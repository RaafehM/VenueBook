import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/controllers/notification_settings_controller.dart';
import 'package:venuebook/application/providers/app_settings_providers.dart';

final notificationSettingsControllerProvider =
    StateNotifierProvider<
      NotificationSettingsController,
      NotificationSettingsState
    >((ref) {
      final repository = ref.watch(appSettingsRepositoryProvider);
      return NotificationSettingsController(settingsRepository: repository);
    });
