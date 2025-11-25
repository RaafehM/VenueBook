import 'package:venuebook/domain/entities/theme_preference.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ThemeController extends StateNotifier<ThemePreference> {
  ThemeController({required this.settingsRepository})
    : super(ThemePreference.light) {
    _restore();
  }

  final AppSettingsRepository settingsRepository;
  static const _themeKey = 'app_theme_preference';

  Future<void> _restore() async {
    final stored = await settingsRepository.read(_themeKey);
    if (stored == null) {
      return;
    }
    final resolved = ThemePreferenceStorage.fromStorage(stored);
    if (resolved != state) {
      state = resolved;
    }
  }

  Future<void> setTheme(ThemePreference preference) async {
    if (state == preference) {
      return;
    }
    state = preference;
    await settingsRepository.upsert(_themeKey, preference.storageValue);
  }
}

