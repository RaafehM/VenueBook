import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/controllers/theme_controller.dart';
import 'package:venuebook/application/providers/app_settings_providers.dart';
import 'package:venuebook/domain/entities/theme_preference.dart';

final themeControllerProvider =
    StateNotifierProvider<ThemeController, ThemePreference>((ref) {
      final repository = ref.watch(appSettingsRepositoryProvider);
      return ThemeController(settingsRepository: repository);
    });


